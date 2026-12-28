import 'dotenv/config';
import { ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import {
  BookingStatus,
  LuggageType,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { JwtService } from '@nestjs/jwt';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import type { App } from 'supertest/types.js';
import { AppModule } from '../src/app.module.js';
import { PrismaService } from '../src/prisma/prisma.service.js';

describe('Message sending rate limit (PostgreSQL)', () => {
  let app: import('@nestjs/common').INestApplication<App> | undefined;
  let prisma: PrismaService | undefined;
  let userId = '';
  let travelerId = '';
  let tripId = '';
  let conversationId = '';
  let bookingId = '';
  let token = '';

  beforeAll(async () => {
    if (!process.env.DATABASE_URL || !process.env.JWT_ACCESS_SECRET) {
      throw new Error(
        'DATABASE_URL and JWT_ACCESS_SECRET are required for message rate-limit tests.',
      );
    }

    const moduleFixture = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = moduleFixture.createNestApplication();
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(
      new ValidationPipe({
        transform: true,
        whitelist: true,
        forbidNonWhitelisted: true,
        forbidUnknownValues: true,
        transformOptions: { enableImplicitConversion: false },
      }),
    );
    await app.init();
    prisma = app.get(PrismaService);
    const jwt = app.get(JwtService);
    const email = `messages-rate-${randomUUID()}@example.com`;
    const user = await prisma.user.create({
      data: { email, identityStatus: UserIdentityStatus.VERIFIED },
    });
    userId = user.id;
    token = await jwt.signAsync({
      sub: user.id,
      email,
      tokenUse: 'access',
    });

    const travelerEmail = `messages-rate-traveler-${randomUUID()}@example.com`;
    const traveler = await prisma.user.create({
      data: {
        email: travelerEmail,
        identityStatus: UserIdentityStatus.VERIFIED,
      },
    });
    travelerId = traveler.id;
    const trip = await prisma.trip.create({
      data: {
        travelerId: traveler.id,
        originCity: 'Paris',
        destinationCity: 'Lyon',
        originCityId: 2_988_507,
        destinationCityId: 2_996_944,
        departureAt: new Date(Date.now() + 48 * 60 * 60 * 1_000),
        totalGrams: 10_000,
        remainingGrams: 10_000,
        luggageType: LuggageType.HOLD,
        pricePerKgCents: 1_000,
        status: TripStatus.PUBLISHED,
      },
    });
    tripId = trip.id;
    const conversation = await prisma.conversation.create({
      data: {
        tripId,
        senderId: user.id,
        travelerId: traveler.id,
      },
      select: { id: true },
    });
    conversationId = conversation.id;
    bookingId = (
      await prisma.booking.create({
        data: {
          tripId,
          senderId: user.id,
          conversationId,
          grams: 1_000,
          declaredValueCents: 0,
          status: BookingStatus.REQUESTED,
          expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1_000),
        },
      })
    ).id;
  });

  afterAll(async () => {
    if (prisma) {
      await prisma.booking.deleteMany({ where: { id: bookingId } });
      await prisma.conversation.deleteMany({
        where: { id: conversationId },
      });
      await prisma.trip.deleteMany({ where: { id: tripId } });
      await prisma.user.deleteMany({
        where: { id: { in: [userId, travelerId].filter(Boolean) } },
      });
      await app?.close();
    }
  });

  it('allows ten messages per minute and rejects the next send', async () => {
    if (!app)
      throw new Error('The message rate-limit test app is not initialized.');
    const endpoint = `/api/v1/bookings/${bookingId}/messages`;
    for (let attempt = 1; attempt <= 10; attempt++) {
      await request(app.getHttpServer())
        .post(endpoint)
        .set('Authorization', `Bearer ${token}`)
        .send({ content: `Message ${attempt}` })
        .expect(201);
    }
    await request(app.getHttpServer())
      .post(endpoint)
      .set('Authorization', `Bearer ${token}`)
      .send({ content: 'Message 11' })
      .expect(429);
  });
});
