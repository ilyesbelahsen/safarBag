import 'dotenv/config';
import { ValidationPipe } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { BookingStatus } from '@prisma/client';
import { Test, TestingModule } from '@nestjs/testing';
import { AppModule } from '../src/app.module.js';
import { ProfileRetentionService } from '../src/auth/profile-retention.service.js';
import { PrismaService } from '../src/prisma/prisma.service.js';
import { createHash, createHmac, randomBytes, randomUUID } from 'node:crypto';
import sharp from 'sharp';
import request from 'supertest';
import type { App } from 'supertest/types.js';

describe('Profile and account lifecycle (PostgreSQL)', () => {
  let app: import('@nestjs/common').INestApplication<App> | undefined;
  let prisma: PrismaService | undefined;
  let userId: string;
  let senderId: string;
  let email: string;
  let profileEmailKey: string;
  let accessToken: string;
  const tripIds: string[] = [];
  const bookingIds: string[] = [];

  beforeAll(async () => {
    if (!process.env.DATABASE_URL || !process.env.AUTH_HASH_SECRET) {
      throw new Error(
        'DATABASE_URL and AUTH_HASH_SECRET are required for profile integration tests.',
      );
    }

    const moduleFixture: TestingModule = await Test.createTestingModule({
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

    email = `profile-${randomUUID()}@example.com`;
    profileEmailKey = createHmac('sha256', process.env.AUTH_HASH_SECRET!)
      .update(`email:${email}`)
      .digest('hex');
    const user = await prisma.user.create({
      data: {
        email,
        firstName: 'Profile',
        lastName: 'User',
        birthDate: new Date('1990-01-01T00:00:00.000Z'),
        salutation: 'MADAME',
        passwordHash: 'sensitive-password-hash',
        emailVerifiedAt: new Date(),
        phone: '+33612345678',
        phoneVerifiedAt: new Date(),
        identityStatus: 'VERIFIED',
      },
      select: { id: true },
    });
    userId = user.id;
    const sender = await prisma.user.create({
      data: { email: `sender-${randomUUID()}@example.com` },
      select: { id: true },
    });
    senderId = sender.id;
    accessToken = await app
      .get(JwtService)
      .signAsync({ sub: userId, email, tokenUse: 'access' });
  });

  afterAll(async () => {
    if (prisma) {
      await prisma.$transaction(async (transaction) => {
        const conversations = await transaction.conversation.findMany({
          where: { bookings: { some: { id: { in: bookingIds } } } },
          select: { id: true },
        });
        const conversationIds = conversations.map(({ id }) => id);
        await transaction.bookingDispute.deleteMany({
          where: { bookingId: { in: bookingIds } },
        });
        await transaction.messageReport.deleteMany({
          where: { conversationId: { in: conversationIds } },
        });
        await transaction.message.deleteMany({
          where: { conversationId: { in: conversationIds } },
        });
        await transaction.bookingDeliveryCode.deleteMany({
          where: { bookingId: { in: bookingIds } },
        });
        await transaction.parcelItem.deleteMany({
          where: { bookingId: { in: bookingIds } },
        });
        await transaction.recipient.deleteMany({
          where: { bookingId: { in: bookingIds } },
        });
        await transaction.booking.deleteMany({
          where: { id: { in: bookingIds } },
        });
        await transaction.conversation.deleteMany({
          where: { id: { in: conversationIds } },
        });
        await transaction.trip.deleteMany({ where: { id: { in: tripIds } } });
        await transaction.emailOtp.deleteMany({
          where: { emailKey: profileEmailKey },
        });
        await transaction.emailVerificationChallenge.deleteMany({
          where: { emailKey: profileEmailKey },
        });
        await transaction.otpSendEvent.deleteMany({
          where: { emailKey: profileEmailKey },
        });
        await transaction.authLoginAttempt.deleteMany({
          where: { emailKey: profileEmailKey },
        });
        await transaction.user.deleteMany({
          where: { id: { in: [userId, senderId].filter(Boolean) } },
        });
      });
      await app?.close();
    }
  });

  async function createTrip(status: 'PUBLISHED' | 'COMPLETED') {
    const database = prisma;
    if (!database) throw new Error('The profile test database is unavailable.');
    const trip = await database.trip.create({
      data: {
        travelerId: userId,
        originCity: 'Paris',
        destinationCity: 'Lyon',
        departureAt: new Date(Date.now() + 10 * 24 * 60 * 60 * 1_000),
        totalGrams: 10_000,
        remainingGrams: 10_000,
        luggageType: 'HOLD',
        pricePerKgCents: 500,
        status,
      },
      select: { id: true },
    });
    tripIds.push(trip.id);
    return trip.id;
  }

  async function createBooking(
    tripId: string,
    status: BookingStatus,
  ): Promise<{ id: string; conversationId: string }> {
    const database = prisma;
    if (!database) throw new Error('The profile test database is unavailable.');
    const trip = await database.trip.findUniqueOrThrow({
      where: { id: tripId },
      select: { travelerId: true },
    });
    const conversation = await database.conversation.upsert({
      where: { tripId_senderId: { tripId, senderId } },
      create: { tripId, senderId, travelerId: trip.travelerId },
      update: {},
      select: { id: true },
    });
    const booking = await database.booking.create({
      data: {
        tripId,
        senderId,
        conversationId: conversation.id,
        grams: 1_000,
        declaredValueCents: 2_500,
        expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1_000),
        status,
      },
      select: { id: true },
    });
    bookingIds.push(booking.id);
    return { ...booking, conversationId: conversation.id };
  }

  it('updates profile, protects photos and closes accounts without losing records', async () => {
    const http = app?.getHttpServer();
    const database = prisma;
    if (!http || !database) {
      throw new Error('The profile integration test app was not initialized.');
    }

    await request(http).get('/api/v1/me/photo').expect(401);
    await request(http)
      .get('/api/v1/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .expect(200)
      .expect(({ body }) => {
        expect(body).toMatchObject({
          id: userId,
          email,
          emailVerified: true,
          phoneVerified: true,
          savingsAvailable: false,
          totalTrips: 0,
          profilePhotoAvailable: false,
        });
      });

    await request(http)
      .patch('/api/v1/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({
        name: 'SafarBag User',
        phone: '+33123456789',
        postalAddress: 'Private address',
        description: 'Private description',
      })
      .expect(200)
      .expect(({ body }) => {
        expect(body).toMatchObject({
          name: 'SafarBag User',
          phone: '+33123456789',
          phoneVerified: false,
          postalAddress: 'Private address',
          description: 'Private description',
        });
      });

    await request(http)
      .patch('/api/v1/me/communication-preferences')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ emailProductUpdates: true, emailPromotions: false })
      .expect(200)
      .expect(({ body }) => {
        expect(body.emailProductUpdates).toBe(true);
        expect(body.emailPromotions).toBe(false);
      });

    const png = await sharp({
      create: {
        width: 20,
        height: 12,
        channels: 3,
        background: { r: 230, g: 96, b: 60 },
      },
    })
      .png()
      .toBuffer();
    await request(http)
      .post('/api/v1/me/photo')
      .set('Authorization', `Bearer ${accessToken}`)
      .attach('photo', png, {
        filename: 'avatar.png',
        contentType: 'image/png',
      })
      .expect(201)
      .expect(({ body }) => {
        expect(body.profilePhotoAvailable).toBe(true);
      });
    await request(http)
      .get('/api/v1/me/photo')
      .set('Authorization', `Bearer ${accessToken}`)
      .expect(200)
      .expect('Content-Type', /image\/jpeg/);
    const savedPhoto = await database.user.findUniqueOrThrow({
      where: { id: userId },
      select: { profilePhoto: true, photoContentType: true },
    });
    expect(savedPhoto.photoContentType).toBe('image/jpeg');
    const savedPhotoMetadata = await sharp(savedPhoto.profilePhoto!).metadata();
    expect(savedPhotoMetadata).toMatchObject({
      format: 'jpeg',
      width: 512,
      height: 512,
    });

    await request(http)
      .post('/api/v1/me/photo')
      .set('Authorization', `Bearer ${accessToken}`)
      .attach('photo', Buffer.from('not an image'), {
        filename: 'avatar.jpg',
        contentType: 'image/jpeg',
      })
      .expect(400);

    const oversizedDimensions = await sharp({
      create: {
        width: 4097,
        height: 1,
        channels: 3,
        background: { r: 0, g: 0, b: 0 },
      },
    })
      .png()
      .toBuffer();
    await request(http)
      .post('/api/v1/me/photo')
      .set('Authorization', `Bearer ${accessToken}`)
      .attach('photo', oversizedDimensions, {
        filename: 'oversized.png',
        contentType: 'image/png',
      })
      .expect(400);

    const oversizedFile = await request(http)
      .post('/api/v1/me/photo')
      .set('Authorization', `Bearer ${accessToken}`)
      .attach('photo', Buffer.alloc(5 * 1024 * 1024 + 1), {
        filename: 'oversized.png',
        contentType: 'image/png',
      });
    expect([400, 413]).toContain(oversizedFile.status);

    for (const status of [
      BookingStatus.ACCEPTED,
      BookingStatus.PAID,
      BookingStatus.PICKED_UP,
      BookingStatus.DISPUTED,
    ]) {
      const tripId = await createTrip('PUBLISHED');
      const booking = await createBooking(tripId, status);
      await request(http)
        .delete('/api/v1/me')
        .set('Authorization', `Bearer ${accessToken}`)
        .expect(409);
      await database.booking.delete({ where: { id: booking.id } });
      await database.conversation.delete({
        where: { id: booking.conversationId },
      });
      await database.trip.delete({ where: { id: tripId } });
      bookingIds.splice(bookingIds.indexOf(booking.id), 1);
      tripIds.splice(tripIds.indexOf(tripId), 1);
    }

    const requestedTripId = await createTrip('PUBLISHED');
    const requestedBooking = await createBooking(
      requestedTripId,
      BookingStatus.REQUESTED,
    );
    const deliveredTripId = await createTrip('COMPLETED');
    const deliveredBooking = await createBooking(
      deliveredTripId,
      BookingStatus.DELIVERED,
    );
    const retainedTripId = await createTrip('COMPLETED');
    const retainedBooking = await createBooking(
      retainedTripId,
      BookingStatus.DELIVERED,
    );
    await database.recipient.create({
      data: {
        bookingId: deliveredBooking.id,
        name: 'Private recipient',
        email: 'recipient@example.com',
        phone: '+33123456789',
      },
    });
    await database.parcelItem.create({
      data: {
        bookingId: deliveredBooking.id,
        description: 'Private parcel details',
        category: 'OTHER',
        declaredValueCents: 2_500,
      },
    });
    const message = await database.message.create({
      data: {
        conversationId: deliveredBooking.conversationId,
        authorId: userId,
        content: 'Private message',
      },
      select: { id: true },
    });
    const old = new Date(Date.now() - 366 * 24 * 60 * 60 * 1_000);
    await database.bookingDispute.createMany({
      data: [
        {
          bookingId: deliveredBooking.id,
          openedById: userId,
          reason: 'Open dispute details',
        },
        {
          bookingId: retainedBooking.id,
          openedById: userId,
          reason: 'Resolved dispute details',
          closedAt: old,
        },
      ],
    });
    await database.messageReport.createMany({
      data: [
        {
          conversationId: deliveredBooking.conversationId,
          messageId: message.id,
          reporterId: userId,
          reason: 'OTHER',
          comment: 'Open report details',
        },
        {
          conversationId: retainedBooking.conversationId,
          reporterId: userId,
          reason: 'OTHER',
          comment: 'Handled report details',
          handledAt: old,
        },
      ],
    });
    const emailKey = profileEmailKey;
    await database.emailOtp.create({
      data: {
        emailKey,
        codeHash: 'a'.repeat(64),
        expiresAt: new Date(Date.now() + 10 * 60 * 1_000),
      },
    });
    await database.otpSendEvent.create({
      data: { emailKey, ipKey: 'b'.repeat(64) },
    });
    await database.emailVerificationChallenge.create({
      data: {
        emailKey,
        tokenHash: 'c'.repeat(64),
        expiresAt: new Date(Date.now() + 10 * 60 * 1_000),
      },
    });
    await database.authLoginAttempt.create({
      data: { emailKey, ipKey: 'd'.repeat(64) },
    });
    const refreshToken = randomBytes(32).toString('base64url');
    await database.refreshToken.create({
      data: {
        userId,
        familyId: randomUUID(),
        tokenHash: createHash('sha256').update(refreshToken).digest('hex'),
        expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1_000),
      },
    });

    const purged = await app!.get(ProfileRetentionService).purgeResolvedCases();
    expect(purged).toEqual({ disputes: 1, reports: 1 });
    expect(
      await database.bookingDispute.count({
        where: { bookingId: deliveredBooking.id, closedAt: null },
      }),
    ).toBe(1);
    expect(
      await database.messageReport.count({
        where: {
          conversationId: deliveredBooking.conversationId,
          handledAt: null,
        },
      }),
    ).toBe(1);

    await request(http)
      .delete('/api/v1/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .expect(200)
      .expect({ closed: true });

    const anonymized = await database.user.findUniqueOrThrow({
      where: { id: userId },
    });
    expect(anonymized).toMatchObject({
      email: null,
      name: null,
      firstName: null,
      lastName: null,
      birthDate: null,
      salutation: null,
      passwordHash: null,
      emailVerifiedAt: null,
      phone: null,
      phoneVerifiedAt: null,
      postalAddress: null,
      description: null,
      profilePhoto: null,
      photoContentType: null,
      emailProductUpdates: false,
      emailPromotions: false,
      deletedAt: expect.any(Date),
    });
    expect(anonymized.identityStatus).toBe('UNVERIFIED');
    expect(
      await database.booking.findUniqueOrThrow({
        where: { id: requestedBooking.id },
        select: { status: true },
      }),
    ).toEqual({ status: 'CANCELLED' });
    expect(
      await database.trip.findUniqueOrThrow({
        where: { id: requestedTripId },
        select: { status: true },
      }),
    ).toEqual({ status: 'CANCELLED' });
    expect(
      await database.booking.findUniqueOrThrow({
        where: { id: deliveredBooking.id },
        select: { status: true, declaredValueCents: true },
      }),
    ).toEqual({ status: 'DELIVERED', declaredValueCents: 2_500 });
    expect(
      await database.recipient.findUnique({
        where: { bookingId: deliveredBooking.id },
      }),
    ).toBeNull();
    expect(
      await database.parcelItem.findFirstOrThrow({
        where: { bookingId: deliveredBooking.id },
        select: { description: true },
      }),
    ).toEqual({ description: '[removed]' });
    expect(
      await database.message.findUniqueOrThrow({
        where: { id: message.id },
        select: { content: true },
      }),
    ).toEqual({ content: '[removed]' });
    expect(
      await database.bookingDispute.findUniqueOrThrow({
        where: { bookingId: deliveredBooking.id },
        select: { reason: true, closedAt: true },
      }),
    ).toEqual({ reason: '[removed]', closedAt: null });
    expect(
      await database.messageReport.findFirstOrThrow({
        where: { conversationId: deliveredBooking.conversationId },
        select: { comment: true, handledAt: true },
      }),
    ).toEqual({ comment: null, handledAt: null });
    expect(await database.emailOtp.count({ where: { emailKey } })).toBe(0);
    expect(
      await database.emailVerificationChallenge.count({ where: { emailKey } }),
    ).toBe(0);
    expect(await database.otpSendEvent.count({ where: { emailKey } })).toBe(0);
    expect(await database.authLoginAttempt.count({ where: { emailKey } })).toBe(
      0,
    );
    expect(await database.refreshToken.count({ where: { userId } })).toBe(0);
    await request(http)
      .get('/api/v1/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .expect(401);
    await request(http)
      .post('/api/v1/auth/refresh')
      .send({ refreshToken })
      .expect(401);
  });
});
