import 'dotenv/config';
import { ServiceUnavailableException, ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import {
  BookingStatus,
  LuggagePricingMode,
  LuggageType,
  ParcelCategory,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { JwtService } from '@nestjs/jwt';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import type { App } from 'supertest/types.js';
import { AppModule } from '../src/app.module.js';
import { DeliveryCodeEmailService } from '../src/bookings/delivery-code-email.service.js';
import { PrismaService } from '../src/prisma/prisma.service.js';

describe('Booking delivery workflow (PostgreSQL)', () => {
  let app: import('@nestjs/common').INestApplication<App> | undefined;
  let prisma: PrismaService | undefined;
  const userIds: string[] = [];
  const tripIds: string[] = [];
  const users: Record<
    'traveler' | 'sender' | 'other',
    { id: string; email: string }
  > = {
    traveler: { id: '', email: '' },
    sender: { id: '', email: '' },
    other: { id: '', email: '' },
  };
  const tokens: Record<keyof typeof users, string> = {
    traveler: '',
    sender: '',
    other: '',
  };
  const sentEmails: Array<{ email: string; code: string }> = [];
  let failNextEmail = false;

  const emailService = {
    async sendDeliveryCode(email: string, code: string): Promise<void> {
      if (failNextEmail) {
        failNextEmail = false;
        throw new ServiceUnavailableException('Test e-mail failure.');
      }
      sentEmails.push({ email, code });
    },
  };

  beforeAll(async () => {
    if (
      !process.env.DATABASE_URL ||
      !process.env.JWT_ACCESS_SECRET ||
      !process.env.AUTH_HASH_SECRET
    ) {
      throw new Error(
        'DATABASE_URL, JWT_ACCESS_SECRET, and AUTH_HASH_SECRET are required for delivery integration tests.',
      );
    }

    const moduleFixture = await Test.createTestingModule({
      imports: [AppModule],
    })
      .overrideProvider(DeliveryCodeEmailService)
      .useValue(emailService)
      .compile();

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

    for (const kind of Object.keys(users) as (keyof typeof users)[]) {
      const email = `delivery-${kind}-${randomUUID()}@example.com`;
      const user = await prisma.user.create({
        data: { email, identityStatus: UserIdentityStatus.VERIFIED },
      });
      userIds.push(user.id);
      users[kind] = { id: user.id, email };
      tokens[kind] = await jwt.signAsync({
        sub: user.id,
        email,
        tokenUse: 'access',
      });
    }
  });

  afterAll(async () => {
    if (prisma) {
      await prisma.$transaction(async (transaction) => {
        await transaction.booking.deleteMany({
          where: { tripId: { in: tripIds } },
        });
        await transaction.conversation.deleteMany({
          where: { tripId: { in: tripIds } },
        });
        await transaction.trip.deleteMany({ where: { id: { in: tripIds } } });
        await transaction.user.deleteMany({ where: { id: { in: userIds } } });
      });
      await app?.close();
    }
  });

  beforeEach(() => {
    sentEmails.length = 0;
    failNextEmail = false;
  });

  async function createTrip() {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await prisma.trip.create({
      data: {
        travelerId: users.traveler.id,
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
        luggageOptions: {
          create: {
            luggageType: LuggageType.HOLD,
            pricingMode: LuggagePricingMode.PER_KILO,
            totalGrams: 10_000,
            remainingGrams: 10_000,
            pricePerKgCents: 1_000,
          },
        },
      },
      include: { luggageOptions: { select: { id: true } } },
    });
    tripIds.push(trip.id);
    return trip;
  }

  function api() {
    if (!app) throw new Error('The integration test app is not initialized.');
    return request(app.getHttpServer());
  }

  async function createAcceptedBooking() {
    const trip = await createTrip();
    const created = await api()
      .post('/api/v1/bookings')
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({
        tripId: trip.id,
        luggageOptionId: trip.luggageOptions[0].id,
        grams: 1_000,
        items: [
          {
            description: 'Books',
            category: ParcelCategory.BOOKS,
            declaredValueCents: 5_000,
          },
        ],
        recipient: {
          name: 'Recipient',
          email: `recipient-${randomUUID()}@example.com`,
        },
      })
      .expect(201);
    const bookingId = created.body.id as string;
    await api()
      .post(`/api/v1/bookings/${bookingId}/accept`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    return {
      trip,
      bookingId,
      recipientEmail: created.body.recipient.email as string,
    };
  }

  async function confirmPickup(bookingId: string) {
    return api()
      .post(`/api/v1/bookings/${bookingId}/pickup`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
  }

  async function ageSuccessfulSends(bookingId: string, ageMs: number) {
    if (!prisma) throw new Error('Prisma is not initialized.');
    await prisma.deliveryCodeEmailSend.updateMany({
      where: { bookingId },
      data: { sentAt: new Date(Date.now() - ageMs) },
    });
  }

  it('authorizes pickup to the traveler, emails the recipient, and never returns the code', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const { bookingId, recipientEmail } = await createAcceptedBooking();

    await api().post(`/api/v1/bookings/${bookingId}/pickup`).expect(401);
    await api()
      .post(`/api/v1/bookings/${bookingId}/pickup`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(403);
    await api()
      .post(`/api/v1/bookings/${bookingId}/pickup`)
      .set('Authorization', `Bearer ${tokens.other}`)
      .expect(403);
    expect(sentEmails).toHaveLength(0);

    const response = await confirmPickup(bookingId);
    expect(response.body).toMatchObject({
      status: BookingStatus.PICKED_UP,
      delivery: { attemptsRemaining: 15, sendsRemaining: 9 },
    });
    expect(response.body).not.toHaveProperty('code');
    expect(response.body).not.toHaveProperty('codeHash');
    expect(response.body).not.toHaveProperty('deliveryCode');
    expect(sentEmails).toHaveLength(1);
    expect(sentEmails[0].email).toBe(recipientEmail);
    expect(sentEmails[0].code).toMatch(/^\d{6}$/);

    const persisted = await prisma.bookingDeliveryCode.findUniqueOrThrow({
      where: { bookingId },
    });
    expect(persisted.codeHash).toMatch(/^[a-f0-9]{64}$/);
    expect(persisted.codeHash).not.toBe(sentEmails[0].code);
    expect(persisted.pendingCodeHash).toBeNull();
    expect(persisted.expiresAt?.getTime()).toBeGreaterThan(
      Date.now() + 29 * 24 * 60 * 60 * 1_000,
    );

    const senderView = await api()
      .get(`/api/v1/bookings/${bookingId}`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(200);
    expect(senderView.body).not.toHaveProperty('code');
    expect(senderView.body).not.toHaveProperty('codeHash');
    expect(senderView.body).not.toHaveProperty('deliveryCode');
    await api()
      .post(`/api/v1/bookings/${bookingId}/delivery-code/resend`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(403);
  });

  it('requires the traveler to enter the one-use code and advances to delivered once', async () => {
    const { bookingId } = await createAcceptedBooking();
    await confirmPickup(bookingId);
    const code = sentEmails[0].code;

    await api()
      .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
      .send({ code })
      .expect(401);
    await api()
      .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({ code })
      .expect(403);
    await api()
      .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
      .set('Authorization', `Bearer ${tokens.other}`)
      .send({ code })
      .expect(403);
    await api()
      .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .send({ code: 'invalid' })
      .expect(400);

    const delivered = await api()
      .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .send({ code })
      .expect(200);
    expect(delivered.body.status).toBe(BookingStatus.DELIVERED);
    expect(delivered.body).not.toHaveProperty('code');
    expect(delivered.body).not.toHaveProperty('codeHash');

    await api()
      .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .send({ code })
      .expect(409);
    await api()
      .post(`/api/v1/bookings/${bookingId}/disputes`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({ reason: 'Too late.' })
      .expect(409);
  });

  it('invalidates the previous code on resend and enforces hourly and lifetime send limits', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const { bookingId } = await createAcceptedBooking();
    await confirmPickup(bookingId);
    const firstCode = sentEmails[0].code;
    await prisma.bookingDeliveryCode.update({
      where: { bookingId },
      data: { expiresAt: new Date(Date.now() - 1) },
    });

    await api()
      .post(`/api/v1/bookings/${bookingId}/delivery-code/resend`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(429);
    expect(sentEmails).toHaveLength(1);
    await api()
      .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .send({ code: firstCode })
      .expect(409);

    await ageSuccessfulSends(bookingId, 61_000);
    await api()
      .post(`/api/v1/bookings/${bookingId}/delivery-code/resend`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    const secondCode = sentEmails[1].code;
    expect(secondCode).not.toBe(firstCode);
    const renewed = await prisma.bookingDeliveryCode.findUniqueOrThrow({
      where: { bookingId },
    });
    expect(renewed.expiresAt?.getTime()).toBeGreaterThan(
      Date.now() + 29 * 24 * 60 * 60 * 1_000,
    );

    await api()
      .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .send({ code: firstCode })
      .expect(400);

    await ageSuccessfulSends(bookingId, 61_000);
    await api()
      .post(`/api/v1/bookings/${bookingId}/delivery-code/resend`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    await ageSuccessfulSends(bookingId, 61_000);
    await api()
      .post(`/api/v1/bookings/${bookingId}/delivery-code/resend`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(429);
    expect(sentEmails).toHaveLength(3);

    for (let send = 3; send < 10; send++) {
      await ageSuccessfulSends(bookingId, 2 * 60 * 60 * 1_000);
      await api()
        .post(`/api/v1/bookings/${bookingId}/delivery-code/resend`)
        .set('Authorization', `Bearer ${tokens.traveler}`)
        .expect(200);
    }
    expect(sentEmails).toHaveLength(10);

    await ageSuccessfulSends(bookingId, 2 * 60 * 60 * 1_000);
    const exhausted = await api()
      .post(`/api/v1/bookings/${bookingId}/delivery-code/resend`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(429);
    expect(exhausted.body.message).toContain('limit');
    expect(sentEmails).toHaveLength(10);
  });

  it('does not count failed e-mail delivery and keeps failed attempts across resends', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const { bookingId } = await createAcceptedBooking();
    failNextEmail = true;
    await api()
      .post(`/api/v1/bookings/${bookingId}/pickup`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(503);

    let delivery = await prisma.bookingDeliveryCode.findUniqueOrThrow({
      where: { bookingId },
    });
    expect(delivery.successfulSends).toBe(0);
    expect(delivery.pendingSendId).toBeNull();
    expect(
      await prisma.deliveryCodeEmailSend.count({ where: { bookingId } }),
    ).toBe(0);

    await api()
      .post(`/api/v1/bookings/${bookingId}/delivery-code/resend`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    const wrongCode = '000000';
    for (let attempt = 0; attempt < 8; attempt++) {
      await api()
        .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
        .set('Authorization', `Bearer ${tokens.traveler}`)
        .send({ code: wrongCode })
        .expect(400);
    }

    await ageSuccessfulSends(bookingId, 61_000);
    await api()
      .post(`/api/v1/bookings/${bookingId}/delivery-code/resend`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    const refreshed = await api()
      .get(`/api/v1/bookings/${bookingId}`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    expect(refreshed.body.delivery).toMatchObject({
      attemptsRemaining: 7,
      sendsRemaining: 8,
    });

    for (let attempt = 0; attempt < 6; attempt++) {
      await api()
        .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
        .set('Authorization', `Bearer ${tokens.traveler}`)
        .send({ code: wrongCode })
        .expect(400);
    }
    await api()
      .post(`/api/v1/bookings/${bookingId}/confirm-delivery`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .send({ code: wrongCode })
      .expect(429);

    delivery = await prisma.bookingDeliveryCode.findUniqueOrThrow({
      where: { bookingId },
    });
    expect(delivery.failedAttempts).toBe(15);
    await ageSuccessfulSends(bookingId, 2 * 60 * 60 * 1_000);
    await api()
      .post(`/api/v1/bookings/${bookingId}/delivery-code/resend`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(429);

    const disputed = await api()
      .post(`/api/v1/bookings/${bookingId}/disputes`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({ reason: 'The code could not be validated.' })
      .expect(200);
    expect(disputed.body.status).toBe(BookingStatus.DISPUTED);
  });

  it('requires an e-mail recipient and only allows disputes after pickup', async () => {
    const trip = await createTrip();
    await api()
      .post('/api/v1/bookings')
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({
        tripId: trip.id,
        luggageOptionId: trip.luggageOptions[0].id,
        grams: 1_000,
        items: [
          {
            description: 'Books',
            category: ParcelCategory.BOOKS,
            declaredValueCents: 0,
          },
        ],
        recipient: { name: 'No e-mail', phone: '+33612345678' },
      })
      .expect(400);

    const accepted = await createAcceptedBooking();
    await api()
      .post(`/api/v1/bookings/${accepted.bookingId}/disputes`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({ reason: 'Too early.' })
      .expect(409);
    await confirmPickup(accepted.bookingId);
    await api()
      .post(`/api/v1/bookings/${accepted.bookingId}/disputes`)
      .set('Authorization', `Bearer ${tokens.other}`)
      .send({ reason: 'Not a participant.' })
      .expect(403);
    await api()
      .post(`/api/v1/bookings/${accepted.bookingId}/disputes`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({ reason: '   ' })
      .expect(400);
    await api()
      .post(`/api/v1/bookings/${accepted.bookingId}/disputes`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({ reason: 'x'.repeat(1_001) })
      .expect(400);

    await api()
      .post(`/api/v1/bookings/${accepted.bookingId}/cancel`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(409);
    const dispute = await api()
      .post(`/api/v1/bookings/${accepted.bookingId}/disputes`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .send({ reason: 'The parcel arrived damaged.' })
      .expect(200);
    expect(dispute.body.status).toBe(BookingStatus.DISPUTED);
    expect(
      await prisma?.bookingDispute.findUnique({
        where: { bookingId: accepted.bookingId },
      }),
    ).toMatchObject({
      openedById: users.traveler.id,
      reason: 'The parcel arrived damaged.',
    });
  });
});
