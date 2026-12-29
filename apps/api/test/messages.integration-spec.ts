import 'dotenv/config';
import { ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import {
  LuggagePricingMode,
  LuggageType,
  MessageReportReason,
  ParcelCategory,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { JwtService } from '@nestjs/jwt';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import type { App } from 'supertest/types.js';
import { AppModule } from '../src/app.module.js';
import { PrismaService } from '../src/prisma/prisma.service.js';

const PARIS_CITY_ID = 2_988_507;
const LYON_CITY_ID = 2_996_944;

describe('Messages API (PostgreSQL)', () => {
  let app: import('@nestjs/common').INestApplication<App> | undefined;
  let prisma: PrismaService | undefined;
  const userIds: string[] = [];
  const tripIds: string[] = [];
  const users: Record<
    'traveler' | 'sender' | 'other' | 'limited',
    { id: string; email: string }
  > = {
    traveler: { id: '', email: '' },
    sender: { id: '', email: '' },
    other: { id: '', email: '' },
    limited: { id: '', email: '' },
  };
  const tokens: Record<keyof typeof users, string> = {
    traveler: '',
    sender: '',
    other: '',
  };

  beforeAll(async () => {
    if (!process.env.DATABASE_URL || !process.env.JWT_ACCESS_SECRET) {
      throw new Error(
        'DATABASE_URL and JWT_ACCESS_SECRET are required for messages integration tests.',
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

    for (const kind of Object.keys(users) as (keyof typeof users)[]) {
      const email = `messages-${kind}-${randomUUID()}@example.com`;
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
    if (!prisma) return;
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
  });

  function api() {
    if (!app) {
      throw new Error('The messages integration test app is not initialized.');
    }
    return request(app.getHttpServer());
  }

  async function createTrip() {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await prisma.trip.create({
      data: {
        travelerId: users.traveler.id,
        originCity: 'Paris',
        destinationCity: 'Lyon',
        originCityId: PARIS_CITY_ID,
        destinationCityId: LYON_CITY_ID,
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

  async function createBooking() {
    const trip = await createTrip();
    const response = await api()
      .post('/api/v1/bookings')
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({
        tripId: trip.id,
        luggageOptionId: trip.luggageOptions[0].id,
        grams: 1_000,
        items: [
          {
            description: 'Livres',
            category: ParcelCategory.BOOKS,
            declaredValueCents: 1_000,
          },
        ],
        recipient: { name: 'Alex', email: 'alex@example.com' },
      })
      .expect(201);
    return response.body.id as string;
  }

  async function conversationIdFor(bookingId: string) {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const booking = await prisma.booking.findUniqueOrThrow({
      where: { id: bookingId },
      select: { conversationId: true },
    });
    return booking.conversationId;
  }

  function as(user: keyof typeof tokens) {
    return `Bearer ${tokens[user]}`;
  }

  it('requires authentication for conversation, message, and report endpoints', async () => {
    const bookingId = await createBooking();

    await api().get('/api/v1/me/messages/conversations').expect(401);
    await api().get(`/api/v1/bookings/${bookingId}/messages`).expect(401);
    await api()
      .post(`/api/v1/bookings/${bookingId}/messages`)
      .send({ content: 'Bonjour' })
      .expect(401);
    await api()
      .post(`/api/v1/bookings/${bookingId}/reports`)
      .send({ reason: MessageReportReason.OTHER })
      .expect(401);
  });

  it('limits conversation access to the booking participants', async () => {
    const bookingId = await createBooking();

    const senderConversations = await api()
      .get('/api/v1/me/messages/conversations')
      .set('Authorization', as('sender'))
      .expect(200);
    expect(
      senderConversations.body.data.map(
        (conversation: { bookingId: string }) => conversation.bookingId,
      ),
    ).toContain(bookingId);

    const otherConversations = await api()
      .get('/api/v1/me/messages/conversations')
      .set('Authorization', as('other'))
      .expect(200);
    expect(
      otherConversations.body.data.map(
        (conversation: { bookingId: string }) => conversation.bookingId,
      ),
    ).not.toContain(bookingId);

    await api()
      .get(`/api/v1/bookings/${bookingId}/messages`)
      .set('Authorization', as('other'))
      .expect(404);
    await api()
      .post(`/api/v1/bookings/${bookingId}/messages`)
      .set('Authorization', as('other'))
      .send({ content: 'Message privé' })
      .expect(404);
    await api()
      .post(`/api/v1/bookings/${bookingId}/reports`)
      .set('Authorization', as('other'))
      .send({ reason: MessageReportReason.OTHER })
      .expect(404);
  });

  it('opens one private trip conversation and preserves it when booking', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip();

    await api()
      .post(`/api/v1/me/messages/trips/${trip.id}/conversation`)
      .expect(401);
    const opened = await api()
      .post(`/api/v1/me/messages/trips/${trip.id}/conversation`)
      .set('Authorization', as('sender'))
      .expect(201);
    expect(opened.body).toMatchObject({
      tripId: trip.id,
      originCity: 'Paris',
      destinationCity: 'Lyon',
      isBlocked: false,
    });
    await api()
      .post(`/api/v1/me/messages/trips/${trip.id}/conversation`)
      .set('Authorization', as('sender'))
      .expect(201)
      .expect(({ body }) => {
        expect(body.conversationId).toBe(opened.body.conversationId);
      });
    await api()
      .post(`/api/v1/me/messages/trips/${trip.id}/conversation`)
      .set('Authorization', as('traveler'))
      .expect(400);

    const sent = await api()
      .post(
        `/api/v1/messages/conversations/${opened.body.conversationId}/messages`,
      )
      .set('Authorization', as('sender'))
      .send({ content: 'Bonjour avant la réservation' })
      .expect(201);
    await api()
      .get(
        `/api/v1/messages/conversations/${opened.body.conversationId}/messages`,
      )
      .set('Authorization', as('other'))
      .expect(404);
    await api()
      .post(
        `/api/v1/messages/conversations/${opened.body.conversationId}/messages`,
      )
      .set('Authorization', as('other'))
      .send({ content: 'Accès interdit' })
      .expect(404);

    const booking = await api()
      .post('/api/v1/bookings')
      .set('Authorization', as('sender'))
      .send({
        tripId: trip.id,
        luggageOptionId: trip.luggageOptions[0].id,
        grams: 1_000,
        message: 'Je souhaite envoyer cette valise, merci.',
        items: [
          {
            description: 'Livres',
            category: ParcelCategory.BOOKS,
            declaredValueCents: 1_000,
          },
        ],
        recipient: { name: 'Alex', email: 'alex@example.com' },
      })
      .expect(201);
    expect(
      (
        await prisma.booking.findUniqueOrThrow({
          where: { id: booking.body.id },
          select: { conversationId: true },
        })
      ).conversationId,
    ).toBe(opened.body.conversationId);
    const history = await api()
      .get(
        `/api/v1/messages/conversations/${opened.body.conversationId}/messages`,
      )
      .set('Authorization', as('traveler'))
      .expect(200);
    expect(history.body.data).toContainEqual(
      expect.objectContaining({
        id: sent.body.id,
        content: 'Bonjour avant la réservation',
        isMine: false,
      }),
    );
    expect(history.body.data).toContainEqual(
      expect.objectContaining({
        content: 'Je souhaite envoyer cette valise, merci.',
        isMine: false,
      }),
    );

    await api()
      .post(
        `/api/v1/messages/conversations/${opened.body.conversationId}/block`,
      )
      .set('Authorization', as('traveler'))
      .expect(200);
    await api()
      .post(
        `/api/v1/messages/conversations/${opened.body.conversationId}/messages`,
      )
      .set('Authorization', as('sender'))
      .send({ content: 'Après le blocage' })
      .expect(403);
    await api()
      .post(
        `/api/v1/messages/conversations/${opened.body.conversationId}/messages`,
      )
      .set('Authorization', as('traveler'))
      .send({ content: 'Après le blocage' })
      .expect(403);
    await prisma.userBlock.deleteMany({
      where: { blockerId: users.traveler.id, blockedId: users.sender.id },
    });
  });

  it('limits new conversations per sender to ten per hour', async () => {
    for (let index = 0; index < 11; index += 1) {
      const trip = await createTrip();
      const response = await api()
        .post(`/api/v1/me/messages/trips/${trip.id}/conversation`)
        .set('Authorization', as('limited'));
      expect(response.status).toBe(index < 10 ? 201 : 429);
    }
  });

  it('sorts conversations by latest message and tracks unread messages', async () => {
    const firstBookingId = await createBooking();
    const secondBookingId = await createBooking();

    await api()
      .post(`/api/v1/bookings/${firstBookingId}/messages`)
      .set('Authorization', as('sender'))
      .send({ content: 'Dernier message' })
      .expect(201);

    const conversations = await api()
      .get('/api/v1/me/messages/conversations')
      .set('Authorization', as('traveler'))
      .expect(200);
    expect(conversations.body.data[0]).toMatchObject({
      bookingId: firstBookingId,
      unreadCount: 1,
      lastMessage: { content: 'Dernier message', isMine: false },
    });
    expect(conversations.body.data[1].bookingId).toBe(secondBookingId);

    const senderConversations = await api()
      .get('/api/v1/me/messages/conversations')
      .set('Authorization', as('sender'))
      .expect(200);
    expect(senderConversations.body.data[0].unreadCount).toBe(0);

    const page = await api()
      .get(`/api/v1/bookings/${firstBookingId}/messages`)
      .set('Authorization', as('traveler'))
      .expect(200);
    expect(page.body.data).toMatchObject([
      { content: 'Dernier message', isMine: false },
    ]);
    const afterReading = await api()
      .get('/api/v1/me/messages/conversations')
      .set('Authorization', as('traveler'))
      .expect(200);
    expect(afterReading.body.data[0].unreadCount).toBe(0);
  });

  it('paginates message history with stable cursors and restricts report targets', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const bookingId = await createBooking();
    const conversationId = await conversationIdFor(bookingId);
    const messages = await Promise.all(
      Array.from({ length: 3 }, (_, index) =>
        prisma!.message.create({
          data: {
            conversationId,
            authorId: index % 2 === 0 ? users.sender.id : users.traveler.id,
            content: `Message ${index + 1}`,
            createdAt: new Date(Date.now() - (3 - index) * 1_000),
          },
        }),
      ),
    );

    const latest = await api()
      .get(`/api/v1/bookings/${bookingId}/messages`)
      .set('Authorization', as('traveler'))
      .query({ limit: 2 })
      .expect(200);
    expect(
      latest.body.data.map((message: { content: string }) => message.content),
    ).toEqual(['Message 2', 'Message 3']);
    expect(latest.body.pagination.hasMore).toBe(true);

    const older = await api()
      .get(`/api/v1/bookings/${bookingId}/messages`)
      .set('Authorization', as('traveler'))
      .query({ limit: 2, beforeId: latest.body.pagination.nextCursor })
      .expect(200);
    expect(
      older.body.data.map((message: { content: string }) => message.content),
    ).toEqual(['Message 1']);
    expect(
      latest.body.data.some(
        (message: { id: string }) => message.id === older.body.data[0].id,
      ),
    ).toBe(false);

    const receivedMessage = messages.find(
      (message) => message.authorId === users.sender.id,
    );
    if (!receivedMessage) throw new Error('Sender message was not created.');

    await api()
      .post(`/api/v1/bookings/${bookingId}/reports`)
      .set('Authorization', as('sender'))
      .send({
        messageId: receivedMessage.id,
        reason: MessageReportReason.OTHER,
      })
      .expect(400);

    const otherBookingId = await createBooking();
    await api()
      .post(`/api/v1/bookings/${bookingId}/reports`)
      .set('Authorization', as('traveler'))
      .send({
        messageId: messages[0].id,
        reason: MessageReportReason.OTHER,
      })
      .expect(201);
    await api()
      .post(`/api/v1/bookings/${otherBookingId}/reports`)
      .set('Authorization', as('traveler'))
      .send({
        messageId: messages[0].id,
        reason: MessageReportReason.OTHER,
      })
      .expect(404);
  });

  it('accepts private conversation and message reports once per target', async () => {
    const bookingId = await createBooking();
    const conversationId = await conversationIdFor(bookingId);
    const sent = await api()
      .post(`/api/v1/bookings/${bookingId}/messages`)
      .set('Authorization', as('sender'))
      .send({ content: 'Paiement hors application' })
      .expect(201);

    const messageReport = await api()
      .post(`/api/v1/bookings/${bookingId}/reports`)
      .set('Authorization', as('traveler'))
      .send({
        messageId: sent.body.id,
        reason: MessageReportReason.SCAM_OR_OFF_PLATFORM_PAYMENT,
        comment: 'La personne demande un virement externe.',
      })
      .expect(201);
    expect(messageReport.body).toMatchObject({
      conversationId,
      messageId: sent.body.id,
    });
    await api()
      .post(`/api/v1/bookings/${bookingId}/reports`)
      .set('Authorization', as('traveler'))
      .send({
        messageId: sent.body.id,
        reason: MessageReportReason.SCAM_OR_OFF_PLATFORM_PAYMENT,
      })
      .expect(409);

    await api()
      .post(`/api/v1/bookings/${bookingId}/reports`)
      .set('Authorization', as('sender'))
      .send({
        reason: MessageReportReason.OTHER,
        comment: 'Signalement privé de la conversation.',
      })
      .expect(201);
    await api()
      .post(`/api/v1/bookings/${bookingId}/reports`)
      .set('Authorization', as('sender'))
      .send({ reason: MessageReportReason.OTHER })
      .expect(409);
    await api()
      .post(`/api/v1/bookings/${bookingId}/reports`)
      .set('Authorization', as('sender'))
      .send({
        reason: MessageReportReason.PROHIBITED_ITEM,
        comment: 'x'.repeat(501),
      })
      .expect(400);

    if (!prisma) throw new Error('Prisma is not initialized.');
    expect(
      await prisma.messageReport.count({ where: { conversationId } }),
    ).toBe(2);
    const senderConversations = await api()
      .get('/api/v1/me/messages/conversations')
      .set('Authorization', as('sender'))
      .expect(200);
    expect(JSON.stringify(senderConversations.body)).not.toContain(
      'Signalement privé',
    );
  });
});
