import 'dotenv/config';
import { ValidationPipe } from '@nestjs/common';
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
import { APP_GUARD } from '@nestjs/core';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import type { App } from 'supertest/types.js';
import { AppModule } from '../src/app.module.js';
import { PrismaService } from '../src/prisma/prisma.service.js';

const PARIS_CITY_ID = 2_988_507;
const LYON_CITY_ID = 2_996_944;

describe('Bookings API (PostgreSQL)', () => {
  let app: import('@nestjs/common').INestApplication<App> | undefined;
  let prisma: PrismaService | undefined;
  const userIds: string[] = [];
  const tripIds: string[] = [];
  const luggageOptionIds = new Map<string, string>();
  const users: Record<
    'traveler' | 'sender' | 'other' | 'unverified',
    { id: string; email: string }
  > = {
    traveler: { id: '', email: '' },
    sender: { id: '', email: '' },
    other: { id: '', email: '' },
    unverified: { id: '', email: '' },
  };
  const tokens: Record<keyof typeof users, string> = {
    traveler: '',
    sender: '',
    other: '',
    unverified: '',
  };

  async function cleanupTrips() {
    if (!prisma || tripIds.length === 0) return;
    await prisma.$transaction(async (transaction) => {
      await transaction.booking.deleteMany({
        where: { tripId: { in: tripIds } },
      });
      await transaction.conversation.deleteMany({
        where: { tripId: { in: tripIds } },
      });
      await transaction.trip.deleteMany({
        where: { id: { in: tripIds } },
      });
    });
    tripIds.length = 0;
    luggageOptionIds.clear();
  }

  beforeAll(async () => {
    if (!process.env.DATABASE_URL || !process.env.JWT_ACCESS_SECRET) {
      throw new Error(
        'DATABASE_URL and JWT_ACCESS_SECRET are required for bookings integration tests.',
      );
    }

    const moduleFixture = await Test.createTestingModule({
      imports: [AppModule],
    })
      .overrideProvider(APP_GUARD)
      .useValue({ canActivate: () => true })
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
      const email = `bookings-${kind}-${randomUUID()}@example.com`;
      const user = await prisma.user.create({
        data: {
          email,
          identityStatus:
            kind === 'unverified'
              ? UserIdentityStatus.UNVERIFIED
              : UserIdentityStatus.VERIFIED,
        },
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
      await cleanupTrips();
      await prisma.$transaction(async (transaction) => {
        await transaction.user.deleteMany({
          where: { id: { in: userIds } },
        });
      });
      await app?.close();
    }
  });

  afterEach(cleanupTrips);

  async function createTrip({
    travelerId = users.traveler.id,
    luggageType = LuggageType.HOLD,
    totalGrams = 10_000,
    remainingGrams = totalGrams,
    instantBooking = false,
    pricingMode = LuggagePricingMode.PER_KILO,
    price = 1_000,
  }: {
    travelerId?: string;
    luggageType?: LuggageType;
    totalGrams?: number;
    remainingGrams?: number;
    instantBooking?: boolean;
    pricingMode?: LuggagePricingMode;
    price?: number;
  } = {}) {
    if (!prisma) {
      throw new Error(
        'The bookings integration test database is not initialized.',
      );
    }
    const trip = await prisma.trip.create({
      data: {
        travelerId,
        originCity: 'Paris',
        destinationCity: 'Lyon',
        originCityId: PARIS_CITY_ID,
        destinationCityId: LYON_CITY_ID,
        departureAt: new Date(Date.now() + 48 * 60 * 60 * 1_000),
        totalGrams,
        remainingGrams,
        luggageType,
        pricePerKgCents:
          pricingMode === LuggagePricingMode.PER_KILO ? price : 0,
        instantBooking,
        status: TripStatus.PUBLISHED,
        luggageOptions: {
          create:
            pricingMode === LuggagePricingMode.FULL
              ? {
                  luggageType,
                  pricingMode,
                  maxGrams: totalGrams,
                  pricePerBagCents: price,
                }
              : {
                  luggageType,
                  pricingMode,
                  totalGrams,
                  remainingGrams,
                  pricePerKgCents: price,
                },
        },
      },
      include: { luggageOptions: { select: { id: true } } },
    });
    tripIds.push(trip.id);
    luggageOptionIds.set(trip.id, trip.luggageOptions[0].id);
    return trip;
  }

  async function optionRemainingGrams(tripId: string): Promise<number | null> {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const optionId = luggageOptionIds.get(tripId);
    if (!optionId) throw new Error('The trip luggage option is unavailable.');
    const option = await prisma.tripLuggageOption.findUniqueOrThrow({
      where: { id: optionId },
      select: { remainingGrams: true },
    });
    return option.remainingGrams;
  }

  async function addLuggageOption(
    tripId: string,
    luggageType: LuggageType,
    pricingMode: LuggagePricingMode,
    priceCents: number,
    grams = 5_000,
  ): Promise<string> {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const option = await prisma.tripLuggageOption.create({
      data: {
        tripId,
        luggageType,
        pricingMode,
        ...(pricingMode === LuggagePricingMode.FULL
          ? { maxGrams: grams, pricePerBagCents: priceCents }
          : {
              totalGrams: grams,
              remainingGrams: grams,
              pricePerKgCents: priceCents,
            }),
      },
      select: { id: true },
    });
    return option.id;
  }

  function api() {
    if (!app) {
      throw new Error('The bookings integration test app is not initialized.');
    }
    return request(app.getHttpServer());
  }

  function payload(tripId: string, overrides: Record<string, unknown> = {}) {
    return {
      tripId,
      luggageOptionId: luggageOptionIds.get(tripId),
      grams: 2_500,
      items: [
        {
          description: 'Livres',
          category: ParcelCategory.BOOKS,
          declaredValueCents: 5_000,
        },
      ],
      recipient: {
        name: 'Alex Destinataire',
        email: 'alex@example.com',
      },
      ...overrides,
    };
  }

  function requestBooking(
    tripId: string,
    token = tokens.sender,
    overrides: Record<string, unknown> = {},
  ) {
    return api()
      .post('/api/v1/bookings')
      .set('Authorization', `Bearer ${token}`)
      .send(payload(tripId, overrides));
  }

  it('creates a declared request for verified users without reserving capacity', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip();

    await api().post('/api/v1/bookings').send(payload(trip.id)).expect(401);
    const response = await requestBooking(trip.id).expect(201);

    expect(response.body).toMatchObject({
      tripId: trip.id,
      senderId: users.sender.id,
      grams: 2_500,
      declaredValueCents: 5_000,
      transportAmountCents: 2_500,
      serviceFeeCents: 375,
      totalAmountCents: 2_875,
      status: BookingStatus.REQUESTED,
      trip: {
        originCityId: PARIS_CITY_ID,
        destinationCityId: LYON_CITY_ID,
        traveler: {
          id: users.traveler.id,
          firstName: null,
          description: null,
          identityVerified: true,
          profilePhotoAvailable: false,
          rating: null,
          reviewCount: 0,
        },
      },
      parcelItems: [
        {
          description: 'Livres',
          category: ParcelCategory.BOOKS,
          declaredValueCents: 5_000,
        },
      ],
      recipient: {
        name: 'Alex Destinataire',
        email: 'alex@example.com',
      },
    });
    expect(response.body.trip.traveler).not.toHaveProperty('email');
    expect(response.body.trip.traveler).not.toHaveProperty('name');
    expect(new Date(response.body.expiresAt).getTime()).toBeGreaterThanOrEqual(
      Date.now() + 23 * 60 * 60 * 1_000,
    );
    expect(
      await prisma.booking.findUniqueOrThrow({
        where: { id: response.body.id as string },
        select: {
          transportAmountCents: true,
          serviceFeeCents: true,
          totalAmountCents: true,
        },
      }),
    ).toEqual({
      transportAmountCents: 2_500,
      serviceFeeCents: 375,
      totalAmountCents: 2_875,
    });
    expect(await optionRemainingGrams(trip.id)).toBe(trip.totalGrams);

    await requestBooking(trip.id, tokens.sender, {
      recipient: { name: 'No contact' },
    }).expect(400);
    await requestBooking(trip.id, tokens.sender, {
      recipient: { name: 'Phone only', phone: '+33612345678' },
    }).expect(400);
    await requestBooking(trip.id, tokens.sender, {
      message: 'x'.repeat(2_001),
    }).expect(400);
    await requestBooking(trip.id, tokens.unverified).expect(403);
    await requestBooking(trip.id, tokens.sender, {
      grams: trip.totalGrams + 1,
    }).expect(409);
  });

  it('adds an optional booking message to the trip conversation', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip();
    const response = await requestBooking(trip.id, tokens.sender, {
      message: 'Je vous remercie pour ce trajet.',
    }).expect(201);
    const booking = await prisma.booking.findUniqueOrThrow({
      where: { id: response.body.id as string },
      select: { conversationId: true, status: true },
    });
    const messages = await prisma.message.findMany({
      where: { conversationId: booking.conversationId },
      select: { authorId: true, content: true },
    });
    expect(booking.status).toBe(BookingStatus.REQUESTED);
    expect(messages).toEqual([
      {
        authorId: users.sender.id,
        content: 'Je vous remercie pour ce trajet.',
      },
    ]);
  });

  it('confirms instant bookings and atomically deducts capacity', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip({
      totalGrams: 1_000,
      instantBooking: true,
    });

    const booking = await requestBooking(trip.id, tokens.sender, {
      grams: 750,
    }).expect(201);

    expect(booking.body.status).toBe(BookingStatus.ACCEPTED);
    expect(booking.body).toMatchObject({
      transportAmountCents: 750,
      serviceFeeCents: 113,
      totalAmountCents: 863,
    });
    expect(booking.body.expiresAt).toBeNull();
    expect(await optionRemainingGrams(trip.id)).toBe(250);
  });

  it('allows only one concurrent instant booking to consume the remaining capacity', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip({
      totalGrams: 1_000,
      instantBooking: true,
    });
    const attempts = await Promise.all([
      requestBooking(trip.id, tokens.sender, { grams: 750 }),
      requestBooking(trip.id, tokens.other, { grams: 750 }),
    ]);

    expect(attempts.map((response) => response.status).sort()).toEqual([
      201, 409,
    ]);
    const successfulBooking = attempts.find(
      (response) => response.status === 201,
    );
    expect(successfulBooking?.body.status).toBe(BookingStatus.ACCEPTED);
    expect(await optionRemainingGrams(trip.id)).toBe(250);
    expect(
      await prisma.booking.count({
        where: { tripId: trip.id, status: BookingStatus.ACCEPTED },
      }),
    ).toBe(1);
  });

  it('searches and books a combined baggage request as one atomic reservation', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip({
      totalGrams: 5_000,
      instantBooking: true,
      price: 1_000,
    });
    const cabinOptionId = await addLuggageOption(
      trip.id,
      LuggageType.CABIN,
      LuggagePricingMode.FULL,
      2_000,
    );
    const selections = [
      {
        luggageType: LuggageType.HOLD,
        pricingMode: LuggagePricingMode.PER_KILO,
        grams: 3_000,
      },
      {
        luggageType: LuggageType.CABIN,
        pricingMode: LuggagePricingMode.FULL,
      },
    ];

    const search = await api()
      .get('/api/v1/trips/search')
      .query({
        originCityId: PARIS_CITY_ID,
        destinationCityId: LYON_CITY_ID,
        luggage: JSON.stringify(selections),
      })
      .expect(200);
    expect(search.body.data.map((item: { id: string }) => item.id)).toContain(
      trip.id,
    );
    const quote = await api()
      .post(`/api/v1/trips/${trip.id}/quote`)
      .send({ lines: selections })
      .expect(200);
    expect(quote.body).toMatchObject({
      transportAmountCents: 5_000,
      serviceFeeCents: 750,
      totalAmountCents: 5_750,
      lines: [
        { luggageOptionId: luggageOptionIds.get(trip.id) },
        { luggageOptionId: cabinOptionId },
      ],
    });

    const response = await requestBooking(trip.id, tokens.sender, {
      luggageLines: [
        {
          luggageOptionId: luggageOptionIds.get(trip.id),
          luggageType: LuggageType.HOLD,
          pricingMode: LuggagePricingMode.PER_KILO,
          grams: 3_000,
          items: [
            {
              description: 'Livres',
              category: ParcelCategory.BOOKS,
              declaredValueCents: 1_000,
            },
          ],
        },
        {
          luggageOptionId: cabinOptionId,
          luggageType: LuggageType.CABIN,
          pricingMode: LuggagePricingMode.FULL,
          items: [
            {
              description: 'Batterie externe',
              category: ParcelCategory.BATTERIES,
              declaredValueCents: 2_000,
            },
          ],
        },
      ],
      expectedTotalAmountCents: quote.body.totalAmountCents,
    }).expect(201);

    expect(response.body).toMatchObject({
      status: BookingStatus.ACCEPTED,
      totalAmountCents: 5_750,
      luggageLines: [
        { luggageType: LuggageType.HOLD, grams: 3_000 },
        { luggageType: LuggageType.CABIN, grams: null },
      ],
    });
    expect(
      response.body.luggageLines.map(
        (line: { parcelItems: { category: string }[] }) =>
          line.parcelItems[0].category,
      ),
    ).toEqual([ParcelCategory.BOOKS, ParcelCategory.BATTERIES]);
    expect(await optionRemainingGrams(trip.id)).toBe(2_000);
    expect(
      await prisma.tripLuggageOption.findUniqueOrThrow({
        where: { id: cabinOptionId },
        select: { isBooked: true },
      }),
    ).toEqual({ isBooked: true });
    await api()
      .post(`/api/v1/bookings/${response.body.id}/cancel`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(200);
    expect(await optionRemainingGrams(trip.id)).toBe(5_000);
    expect(
      await prisma.tripLuggageOption.findUniqueOrThrow({
        where: { id: cabinOptionId },
        select: { isBooked: true },
      }),
    ).toEqual({ isBooked: false });
  });

  it('returns a refreshed bundle price without claiming capacity when an offer changes', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip({
      totalGrams: 5_000,
      instantBooking: true,
      price: 1_000,
    });
    const cabinOptionId = await addLuggageOption(
      trip.id,
      LuggageType.CABIN,
      LuggagePricingMode.FULL,
      2_000,
    );
    const lines = [
      {
        luggageOptionId: luggageOptionIds.get(trip.id),
        luggageType: LuggageType.HOLD,
        pricingMode: LuggagePricingMode.PER_KILO,
        grams: 3_000,
        items: [
          {
            description: 'Livres',
            category: ParcelCategory.BOOKS,
            declaredValueCents: 0,
          },
        ],
      },
      {
        luggageOptionId: cabinOptionId,
        luggageType: LuggageType.CABIN,
        pricingMode: LuggagePricingMode.FULL,
        items: [
          {
            description: 'Sac',
            category: ParcelCategory.CLOTHING,
            declaredValueCents: 0,
          },
        ],
      },
    ];
    await prisma.tripLuggageOption.update({
      where: { id: cabinOptionId },
      data: { pricePerBagCents: 3_000 },
    });
    const response = await requestBooking(trip.id, tokens.sender, {
      luggageLines: lines,
      expectedTotalAmountCents: 5_750,
    }).expect(409);
    expect(response.body).toMatchObject({
      code: 'BOOKING_PRICE_CHANGED',
      currentTotalAmountCents: 6_900,
    });
    expect(await optionRemainingGrams(trip.id)).toBe(5_000);
    expect(
      await prisma.tripLuggageOption.findUniqueOrThrow({
        where: { id: cabinOptionId },
        select: { isBooked: true },
      }),
    ).toEqual({ isBooked: false });
  });

  it('prevents concurrent combined bookings from partially consuming capacity', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip({
      totalGrams: 5_000,
      instantBooking: true,
    });
    const cabinOptionId = await addLuggageOption(
      trip.id,
      LuggageType.CABIN,
      LuggagePricingMode.FULL,
      2_000,
    );
    const requestLines = [
      {
        luggageOptionId: luggageOptionIds.get(trip.id),
        luggageType: LuggageType.HOLD,
        pricingMode: LuggagePricingMode.PER_KILO,
        grams: 3_000,
        items: [
          {
            description: 'Livres',
            category: ParcelCategory.BOOKS,
            declaredValueCents: 0,
          },
        ],
      },
      {
        luggageOptionId: cabinOptionId,
        luggageType: LuggageType.CABIN,
        pricingMode: LuggagePricingMode.FULL,
        items: [
          {
            description: 'Sac',
            category: ParcelCategory.CLOTHING,
            declaredValueCents: 0,
          },
        ],
      },
    ];
    const attempts = await Promise.all(
      [tokens.sender, tokens.other].map((token) =>
        requestBooking(trip.id, token, {
          luggageLines: requestLines,
          expectedTotalAmountCents: 5_750,
        }),
      ),
    );
    expect(attempts.map((response) => response.status).sort()).toEqual([
      201, 409,
    ]);
    expect(await optionRemainingGrams(trip.id)).toBe(2_000);
    expect(
      await prisma.tripLuggageOption.findUniqueOrThrow({
        where: { id: cabinOptionId },
        select: { isBooked: true },
      }),
    ).toEqual({ isBooked: true });
    expect(
      await prisma.booking.count({
        where: { tripId: trip.id, status: BookingStatus.ACCEPTED },
      }),
    ).toBe(1);
  });

  it('claims a full-bag option once under concurrent requests and restores it on cancellation', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip({
      totalGrams: 1_000,
      instantBooking: true,
      pricingMode: LuggagePricingMode.FULL,
      price: 2_001,
    });
    const attempts = await Promise.all([
      requestBooking(trip.id, tokens.sender, { grams: 750 }),
      requestBooking(trip.id, tokens.other, { grams: 750 }),
    ]);

    expect(attempts.map((response) => response.status).sort()).toEqual([
      201, 409,
    ]);
    const successfulBooking = attempts.find(
      (response) => response.status === 201,
    )!;
    expect(successfulBooking.body).toMatchObject({
      status: BookingStatus.ACCEPTED,
      transportAmountCents: 2_001,
      serviceFeeCents: 300,
      totalAmountCents: 2_301,
    });
    expect(
      await prisma.tripLuggageOption.findUniqueOrThrow({
        where: { id: luggageOptionIds.get(trip.id) },
        select: { isBooked: true },
      }),
    ).toEqual({ isBooked: true });

    const senderToken =
      successfulBooking.body.senderId === users.sender.id
        ? tokens.sender
        : tokens.other;
    await api()
      .post(`/api/v1/bookings/${successfulBooking.body.id}/cancel`)
      .set('Authorization', `Bearer ${senderToken}`)
      .expect(200);
    await api()
      .post(`/api/v1/bookings/${successfulBooking.body.id}/cancel`)
      .set('Authorization', `Bearer ${senderToken}`)
      .expect(409);
    expect(
      await prisma.tripLuggageOption.findUniqueOrThrow({
        where: { id: luggageOptionIds.get(trip.id) },
        select: { isBooked: true },
      }),
    ).toEqual({ isBooked: false });
  });

  it('accepts a full-bag-only reservation without inventing an aggregate weight', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip({
      totalGrams: 1_000,
      instantBooking: true,
      pricingMode: LuggagePricingMode.FULL,
      price: 2_001,
    });
    const optionId = luggageOptionIds.get(trip.id)!;
    const selection = {
      luggageType: LuggageType.HOLD,
      pricingMode: LuggagePricingMode.FULL,
    };
    const lines = [
      {
        luggageOptionId: optionId,
        ...selection,
        items: [
          {
            description: 'Valise',
            category: ParcelCategory.CLOTHING,
            declaredValueCents: 0,
          },
        ],
      },
    ];
    const quote = await api()
      .post(`/api/v1/trips/${trip.id}/quote`)
      .send({ lines: [selection] })
      .expect(200);

    const booking = await requestBooking(trip.id, tokens.sender, {
      luggageLines: lines,
      expectedTotalAmountCents: quote.body.totalAmountCents,
    }).expect(201);

    expect(booking.body).toMatchObject({
      grams: 0,
      status: BookingStatus.ACCEPTED,
      luggageLines: [{ grams: null, pricingMode: LuggagePricingMode.FULL }],
    });
    await api()
      .post(`/api/v1/bookings/${booking.body.id}/cancel`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(200);
    expect(
      await prisma.tripLuggageOption.findUniqueOrThrow({
        where: { id: optionId },
        select: { isBooked: true },
      }),
    ).toEqual({ isBooked: false });
  });

  it('requires a verified traveler and rejects prohibited categories and values over 300 euros', async () => {
    const unverifiedTrip = await createTrip({
      travelerId: users.unverified.id,
    });
    await requestBooking(unverifiedTrip.id).expect(403);

    const trip = await createTrip();
    const prohibited = [
      ParcelCategory.DANGEROUS_LIQUIDS,
      ParcelCategory.MEDICINES,
      ParcelCategory.CASH,
      ParcelCategory.TOBACCO,
      ParcelCategory.ALCOHOL,
      ParcelCategory.PERISHABLE_FOOD,
      ParcelCategory.WEAPONS,
      ParcelCategory.NARCOTICS,
      ParcelCategory.COUNTERFEITS,
      ParcelCategory.SEALED_LETTERS,
    ];
    for (const category of prohibited) {
      await requestBooking(trip.id, tokens.sender, {
        items: [
          { description: 'Objet interdit', category, declaredValueCents: 0 },
        ],
      }).expect(400);
    }

    await requestBooking(trip.id, tokens.sender, {
      items: [
        {
          description: 'Batterie',
          category: ParcelCategory.BATTERIES,
          declaredValueCents: 0,
        },
      ],
    }).expect(400);
    await requestBooking(trip.id, tokens.sender, {
      items: [
        {
          description: 'Livres',
          category: ParcelCategory.BOOKS,
          declaredValueCents: 15_001,
        },
        {
          description: 'Objet',
          category: ParcelCategory.OTHER,
          declaredValueCents: 15_000,
        },
      ],
    }).expect(400);

    const cabinTrip = await createTrip({ luggageType: LuggageType.CABIN });
    await requestBooking(cabinTrip.id, tokens.sender, {
      items: [
        {
          description: 'Batterie',
          category: ParcelCategory.BATTERIES,
          declaredValueCents: 0,
        },
      ],
    }).expect(201);
  });

  it('limits booking details and actions to participants, and lists sent and received requests', async () => {
    const trip = await createTrip();
    const created = await requestBooking(trip.id).expect(201);
    const id = created.body.id as string;

    await api().get('/api/v1/me/bookings/sent').expect(401);
    await api().get('/api/v1/me/bookings/received').expect(401);

    const sent = await api()
      .get('/api/v1/me/bookings/sent')
      .set('Authorization', `Bearer ${tokens.sender}`)
      .query({ page: 1, limit: 10 })
      .expect(200);
    expect(
      sent.body.data.map((booking: { id: string }) => booking.id),
    ).toContain(id);

    const received = await api()
      .get('/api/v1/me/bookings/received')
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    expect(
      received.body.data.map((booking: { id: string }) => booking.id),
    ).toContain(id);

    await api().get(`/api/v1/bookings/${id}`).expect(401);
    await api()
      .get(`/api/v1/bookings/${id}`)
      .set('Authorization', `Bearer ${tokens.other}`)
      .expect(403);
    await api()
      .post(`/api/v1/bookings/${id}/accept`)
      .set('Authorization', `Bearer ${tokens.other}`)
      .expect(403);
    await api()
      .post(`/api/v1/bookings/${id}/reject`)
      .set('Authorization', `Bearer ${tokens.other}`)
      .expect(403);
    await api()
      .post(`/api/v1/bookings/${id}/cancel`)
      .set('Authorization', `Bearer ${tokens.other}`)
      .expect(403);
    await api()
      .post(`/api/v1/bookings/${id}/accept`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(403);
    await api()
      .post(`/api/v1/bookings/${id}/reject`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(403);
  });

  it('rejects a request without changing capacity and expires unanswered requests after 24 hours', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip();
    const rejected = await requestBooking(trip.id).expect(201);

    await api()
      .post(`/api/v1/bookings/${rejected.body.id}/reject`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    expect(
      (
        await prisma.booking.findUniqueOrThrow({
          where: { id: rejected.body.id },
        })
      ).status,
    ).toBe(BookingStatus.REJECTED);

    const expired = await requestBooking(trip.id).expect(201);
    await prisma.booking.update({
      where: { id: expired.body.id },
      data: { expiresAt: new Date(Date.now() - 1_000) },
    });
    const detail = await api()
      .get(`/api/v1/bookings/${expired.body.id}`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(200);
    expect(detail.body.status).toBe(BookingStatus.EXPIRED);
    await api()
      .post(`/api/v1/bookings/${expired.body.id}/accept`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(409);
    expect(await optionRemainingGrams(trip.id)).toBe(trip.totalGrams);
  });

  it('serializes concurrent acceptances and restores accepted capacity only once on cancellation', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip({ totalGrams: 5_000, remainingGrams: 5_000 });
    const created = await requestBooking(trip.id).expect(201);
    const id = created.body.id as string;

    const acceptances = await Promise.allSettled([
      api()
        .post(`/api/v1/bookings/${id}/accept`)
        .set('Authorization', `Bearer ${tokens.traveler}`)
        .expect(200),
      api()
        .post(`/api/v1/bookings/${id}/accept`)
        .set('Authorization', `Bearer ${tokens.traveler}`)
        .expect(200),
    ]);
    expect(
      acceptances.filter((result) => result.status === 'fulfilled'),
    ).toHaveLength(1);
    expect(
      acceptances.filter((result) => result.status === 'rejected'),
    ).toHaveLength(1);
    expect(await optionRemainingGrams(trip.id)).toBe(2_500);

    const cancellations = await Promise.allSettled([
      api()
        .post(`/api/v1/bookings/${id}/cancel`)
        .set('Authorization', `Bearer ${tokens.sender}`)
        .expect(200),
      api()
        .post(`/api/v1/bookings/${id}/cancel`)
        .set('Authorization', `Bearer ${tokens.traveler}`)
        .expect(200),
    ]);
    expect(
      cancellations.filter((result) => result.status === 'fulfilled'),
    ).toHaveLength(1);
    expect(
      cancellations.filter((result) => result.status === 'rejected'),
    ).toHaveLength(1);

    const finalBooking = await prisma.booking.findUniqueOrThrow({
      where: { id },
    });
    expect(await optionRemainingGrams(trip.id)).toBe(trip.totalGrams);
    expect(finalBooking.status).toBe(BookingStatus.CANCELLED);
  });

  it('lets the traveler refuse an accepted parcel at inspection and restores capacity once', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip({
      totalGrams: 5_000,
      instantBooking: true,
    });
    const created = await requestBooking(trip.id, tokens.sender, {
      grams: 2_000,
    }).expect(201);
    const id = created.body.id as string;

    expect(await optionRemainingGrams(trip.id)).toBe(3_000);
    await api()
      .post(`/api/v1/bookings/${id}/refuse-at-inspection`)
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({ reason: 'Le colis ne correspond pas à la déclaration.' })
      .expect(403);
    await api()
      .post(`/api/v1/bookings/${id}/refuse-at-inspection`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .send({ reason: '   ' })
      .expect(400);

    const refused = await api()
      .post(`/api/v1/bookings/${id}/refuse-at-inspection`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .send({ reason: 'Le colis ne correspond pas à la déclaration.' })
      .expect(200);
    expect(refused.body).toMatchObject({
      status: BookingStatus.REFUSED_AT_INSPECTION,
      inspectionRefusalReason: 'Le colis ne correspond pas à la déclaration.',
    });
    await api()
      .post(`/api/v1/bookings/${id}/refuse-at-inspection`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .send({ reason: 'Second attempt.' })
      .expect(409);
    expect(await optionRemainingGrams(trip.id)).toBe(trip.totalGrams);
  });

  it('summarizes pending requests, unread messages, and unseen sender responses', async () => {
    const travelerBefore = await api()
      .get('/api/v1/me/activity-summary')
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    const senderBefore = await api()
      .get('/api/v1/me/activity-summary')
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(200);
    const trip = await createTrip();
    const created = await requestBooking(trip.id, tokens.sender, {
      message: 'Bonjour.',
    }).expect(201);

    await api().get('/api/v1/me/activity-summary').expect(401);
    const travelerActivity = await api()
      .get('/api/v1/me/activity-summary')
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    expect(travelerActivity.body.pendingBookingRequests).toBe(
      travelerBefore.body.pendingBookingRequests + 1,
    );
    expect(travelerActivity.body.unreadMessages).toBe(
      travelerBefore.body.unreadMessages + 1,
    );

    await api()
      .post(`/api/v1/bookings/${created.body.id}/accept`)
      .set('Authorization', `Bearer ${tokens.traveler}`)
      .expect(200);
    const senderActivity = await api()
      .get('/api/v1/me/activity-summary')
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(200);
    expect(senderActivity.body.unseenBookingResponses).toBe(
      senderBefore.body.unseenBookingResponses + 1,
    );

    await api()
      .post('/api/v1/me/bookings/sent/mark-responses-seen')
      .set('Authorization', `Bearer ${tokens.sender}`)
      .send({ bookingIds: [created.body.id] })
      .expect(200, { updatedCount: 1 });
    const afterSeen = await api()
      .get('/api/v1/me/activity-summary')
      .set('Authorization', `Bearer ${tokens.sender}`)
      .expect(200);
    expect(afterSeen.body.unseenBookingResponses).toBe(
      senderBefore.body.unseenBookingResponses,
    );
  });
});
