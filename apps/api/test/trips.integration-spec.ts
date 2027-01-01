import 'dotenv/config';
import { ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import {
  BookingStatus,
  LuggagePricingMode,
  LuggageType,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { JwtService } from '@nestjs/jwt';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import type { App } from 'supertest/types.js';
import { AppModule } from '../src/app.module.js';
import type { AuthenticatedUser } from '../src/auth/authenticated-request.js';
import { BookingsService } from '../src/bookings/bookings.service.js';
import { PrismaService } from '../src/prisma/prisma.service.js';

const PARIS_CITY_ID = 2_988_507;
const LYON_CITY_ID = 2_996_944;
const MARSEILLE_CITY_ID = 2_995_469;

describe('Trips API (PostgreSQL)', () => {
  let app: import('@nestjs/common').INestApplication<App> | undefined;
  let prisma: PrismaService | undefined;
  let jwt: JwtService | undefined;
  let bookings: BookingsService | undefined;
  const userIds: string[] = [];
  const tripIds: string[] = [];
  const verifiedTripIds: string[] = [];
  const users: Record<'verified' | 'unverified' | 'other', AuthenticatedUser> =
    {
      verified: { id: '', email: '' },
      unverified: { id: '', email: '' },
      other: { id: '', email: '' },
    };
  const tokens: Record<'verified' | 'unverified' | 'other', string> = {
    verified: '',
    unverified: '',
    other: '',
  };

  beforeAll(async () => {
    if (!process.env.DATABASE_URL || !process.env.JWT_ACCESS_SECRET) {
      throw new Error(
        'DATABASE_URL and JWT_ACCESS_SECRET are required for trips integration tests.',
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
    jwt = app.get(JwtService);
    bookings = app.get(BookingsService);

    for (const kind of ['verified', 'unverified', 'other'] as const) {
      const email = `trips-${kind}-${randomUUID()}@example.com`;
      const user = await prisma.user.create({
        data: {
          email,
          ...(kind === 'verified'
            ? {
                name: 'Amina PrivateSurname',
                firstName: 'Amina',
                lastName: 'PrivateSurname',
                phone: '+33123456789',
                description: 'Je voyage souvent.',
              }
            : {}),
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
        await transaction.user.deleteMany({
          where: { id: { in: userIds } },
        });
      });
      await app?.close();
    }
  });

  async function createTrip(
    travelerId = users.verified.id,
    overrides: {
      originCityId?: number;
      destinationCityId?: number;
      departureAt?: Date;
      departureLocalAt?: string;
      arrivalLocalAt?: string | null;
      totalGrams?: number;
      remainingGrams?: number;
      status?: TripStatus;
      pricePerKgCents?: number;
    } = {},
  ) {
    if (!prisma) {
      throw new Error(
        'The trips integration test database is not initialized.',
      );
    }

    const departureAt =
      overrides.departureAt ?? new Date(Date.now() + 2 * 24 * 60 * 60 * 1_000);
    const trip = await prisma.trip.create({
      data: {
        travelerId,
        originCity: 'Paris',
        destinationCity:
          overrides.destinationCityId === MARSEILLE_CITY_ID
            ? 'Marseille'
            : 'Lyon',
        originCityId: overrides.originCityId ?? PARIS_CITY_ID,
        destinationCityId: overrides.destinationCityId ?? LYON_CITY_ID,
        departureAt,
        departureLocalAt:
          overrides.departureLocalAt ?? departureAt.toISOString().slice(0, 16),
        arrivalLocalAt: overrides.arrivalLocalAt,
        totalGrams: overrides.totalGrams ?? 10_000,
        remainingGrams: overrides.remainingGrams ?? 10_000,
        luggageType: LuggageType.HOLD,
        pricePerKgCents: overrides.pricePerKgCents ?? 1_000,
        status: overrides.status ?? TripStatus.PUBLISHED,
        luggageOptions: {
          create: {
            luggageType: LuggageType.HOLD,
            pricingMode: LuggagePricingMode.PER_KILO,
            totalGrams: overrides.totalGrams ?? 10_000,
            remainingGrams: overrides.remainingGrams ?? 10_000,
            pricePerKgCents: overrides.pricePerKgCents ?? 1_000,
          },
        },
      },
    });
    tripIds.push(trip.id);
    if (travelerId === users.verified.id) {
      verifiedTripIds.push(trip.id);
    }
    return trip;
  }

  async function createConversation(tripId: string, senderId: string) {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const conversation = await prisma.conversation.upsert({
      where: { tripId_senderId: { tripId, senderId } },
      create: {
        tripId,
        senderId,
        travelerId: users.verified.id,
      },
      update: {},
      select: { id: true },
    });
    return conversation.id;
  }

  function api() {
    if (!app) {
      throw new Error('The trips integration test app is not initialized.');
    }
    return request(app.getHttpServer());
  }

  it('requires authentication and verified identity to publish a valid trip', async () => {
    const departureAt = new Date(
      Date.now() + 48 * 60 * 60 * 1_000,
    ).toISOString();
    const payload = {
      originCityId: PARIS_CITY_ID,
      destinationCityId: LYON_CITY_ID,
      departureAt,
      departureLocalAt: '2030-01-02T12:30',
      arrivalLocalAt: '2030-01-02T18:45',
      flightNumber: 'AF1234',
      luggageOptions: [
        {
          luggageType: LuggageType.HOLD,
          pricingMode: LuggagePricingMode.PER_KILO,
          totalGrams: 12_500,
          pricePerKgCents: 1_250,
        },
        {
          luggageType: LuggageType.CABIN,
          pricingMode: LuggagePricingMode.FULL,
          maxGrams: 12_000,
          pricePerBagCents: 7_000,
        },
        {
          luggageType: LuggageType.BACKPACK,
          pricingMode: LuggagePricingMode.PER_KILO,
          totalGrams: 10_000,
          pricePerKgCents: 2_000,
        },
      ],
    };

    await api().post('/api/v1/trips').send(payload).expect(401);
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.unverified}`)
      .send(payload)
      .expect(403);

    const response = await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send(payload)
      .expect(201);

    tripIds.push(response.body.id);
    verifiedTripIds.push(response.body.id);
    expect(response.body).toMatchObject({
      travelerId: users.verified.id,
      originCity: 'Paris',
      destinationCity: 'Lyon',
      originCityId: PARIS_CITY_ID,
      destinationCityId: LYON_CITY_ID,
      departureAt: '2030-01-02T11:30:00.000Z',
      totalGrams: 12_500,
      remainingGrams: 12_500,
      departureLocalAt: '2030-01-02T12:30',
      arrivalLocalAt: '2030-01-02T18:45',
      flightNumber: 'AF1234',
      luggageType: LuggageType.HOLD,
      pricePerKgCents: 1_250,
      status: TripStatus.PUBLISHED,
    });
    expect(response.body.luggageOptions).toHaveLength(3);
    expect(response.body.luggageOptions).toEqual(
      expect.arrayContaining([
        expect.objectContaining({
          luggageType: LuggageType.HOLD,
          pricingMode: LuggagePricingMode.PER_KILO,
          totalGrams: 12_500,
          remainingGrams: 12_500,
          pricePerKgCents: 1_250,
        }),
        expect.objectContaining({
          luggageType: LuggageType.CABIN,
          pricingMode: LuggagePricingMode.FULL,
          maxGrams: 12_000,
          pricePerBagCents: 7_000,
          isBooked: false,
        }),
        expect.objectContaining({
          luggageType: LuggageType.BACKPACK,
          pricingMode: LuggagePricingMode.PER_KILO,
        }),
      ]),
    );
    const cabinOptionId = response.body.luggageOptions.find(
      (option: { luggageType: LuggageType }) =>
        option.luggageType === LuggageType.CABIN,
    ).id as string;
    const fixedQuote = await api()
      .get(`/api/v1/trips/${response.body.id}/quote`)
      .query({ luggageOptionId: cabinOptionId, grams: 5_000 })
      .expect(200);
    expect(fixedQuote.body).toEqual({
      luggageOptionId: cabinOptionId,
      amountCents: 8_050,
    });
    const weightSearchPrice = await api()
      .get(`/api/v1/trips/${response.body.id}`)
      .query({ grams: 5_000 })
      .expect(200);
    expect(weightSearchPrice.body).toMatchObject({
      startingPriceCents: 7_188,
      searchPriceCents: 7_188,
    });

    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({ ...payload, flightNumber: undefined })
      .expect(400);
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({ ...payload, departureLocalAt: undefined })
      .expect(400);
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({ ...payload, arrivalLocalAt: undefined })
      .expect(400);
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({ ...payload, flightNumber: 'invalid' })
      .expect(400);
    const normalizedFlightTrip = await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({ ...payload, flightNumber: ' af-1234 ' })
      .expect(201);
    tripIds.push(normalizedFlightTrip.body.id);
    verifiedTripIds.push(normalizedFlightTrip.body.id);
    expect(normalizedFlightTrip.body.flightNumber).toBe('AF1234');
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({ ...payload, destinationCityId: PARIS_CITY_ID })
      .expect(400);

    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({
        ...payload,
        departureAt: '2000-01-01T00:00:00.000Z',
        departureLocalAt: '2000-01-01T00:00',
      })
      .expect(400);
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({ ...payload, departureAt: '2030-01-01T00:00:00' })
      .expect(400);
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({ ...payload, departureLocalAt: '2030-1-1T12:00' })
      .expect(400);
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({
        ...payload,
        luggageOptions: [
          {
            luggageType: LuggageType.HOLD,
            pricingMode: LuggagePricingMode.PER_KILO,
            totalGrams: -1,
            pricePerKgCents: 1_000,
          },
        ],
      })
      .expect(400);
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({ ...payload, luggageOptions: [] })
      .expect(400);
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({
        ...payload,
        luggageOptions: [...payload.luggageOptions, payload.luggageOptions[0]],
      })
      .expect(400);
    await api()
      .post('/api/v1/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({ ...payload, originCityId: 2_147_483_647 })
      .expect(400);
  });

  it('searches published trips with filters and pagination without exposing personal data', async () => {
    const tomorrow = new Date(Date.now() + 24 * 60 * 60 * 1_000);
    const date = tomorrow.toISOString().slice(0, 10);
    const departureAt = new Date(`${date}T12:00:00.000Z`);

    const first = await createTrip(users.verified.id, {
      departureAt,
      totalGrams: 15_000,
      remainingGrams: 8_000,
    });
    const second = await createTrip(users.other.id, {
      departureAt: new Date(departureAt.getTime() + 60_000),
      totalGrams: 15_000,
      remainingGrams: 7_000,
    });
    await createTrip(users.other.id, {
      destinationCityId: MARSEILLE_CITY_ID,
      departureAt,
      remainingGrams: 9_000,
    });
    await createTrip(users.other.id, {
      departureAt,
      remainingGrams: 4_000,
    });
    await createTrip(users.other.id, {
      departureAt,
      remainingGrams: 9_000,
      status: TripStatus.CANCELLED,
    });

    const firstPage = await api()
      .get('/api/v1/trips/search')
      .query({
        originCityId: PARIS_CITY_ID,
        destinationCityId: LYON_CITY_ID,
        date,
        grams: 5_000,
        page: 1,
        limit: 1,
      })
      .expect(200);

    expect(firstPage.body.pagination).toEqual({
      page: 1,
      limit: 1,
      total: 2,
      totalPages: 2,
    });
    expect(firstPage.body.data).toHaveLength(1);
    expect(firstPage.body.data[0].id).toBe(first.id);
    expect(firstPage.body.data[0]).toMatchObject({
      startingPriceCents: 5_750,
      searchPriceCents: 5_750,
      luggageOptions: [
        expect.objectContaining({
          luggageType: LuggageType.HOLD,
          pricingMode: LuggagePricingMode.PER_KILO,
        }),
      ],
    });
    expect(Object.keys(firstPage.body.data[0]).sort()).toEqual(
      [
        'id',
        'originCity',
        'destinationCity',
        'originCityId',
        'destinationCityId',
        'departureAt',
        'departureLocalAt',
        'arrivalLocalAt',
        'totalGrams',
        'remainingGrams',
        'luggageType',
        'pricePerKgCents',
        'luggageOptions',
        'instantBooking',
        'status',
        'traveler',
        'bookingFeeRateBasisPoints',
        'startingPriceCents',
        'startingPriceOptionId',
        'searchPriceCents',
        'searchPriceOptionId',
      ].sort(),
    );
    expect(firstPage.body.data[0]).not.toHaveProperty('travelerId');
    expect(firstPage.body.data[0]).not.toHaveProperty('email');
    expect(firstPage.body.data[0]).not.toHaveProperty('identityStatus');
    expect(firstPage.body.data[0]).not.toHaveProperty('flightNumber');
    expect(firstPage.body.data[0].traveler).toMatchObject({
      id: users.verified.id,
      identityVerified: true,
      profilePhotoAvailable: false,
      rating: null,
      reviewCount: 0,
    });
    expect(firstPage.body.data[0].traveler).not.toHaveProperty('name');
    expect(firstPage.body.data[0].traveler).not.toHaveProperty('email');
    expect(firstPage.body.data[0].traveler).not.toHaveProperty('lastName');
    expect(firstPage.body.data[0].traveler).not.toHaveProperty('phone');

    const secondPage = await api()
      .get('/api/v1/trips/search')
      .query({
        originCityId: PARIS_CITY_ID,
        destinationCityId: LYON_CITY_ID,
        date,
        grams: 5_000,
        page: 2,
        limit: 1,
      })
      .expect(200);
    expect(secondPage.body.data).toHaveLength(1);
    expect(secondPage.body.data[0].id).toBe(second.id);

    await api().get('/api/v1/trips/search').query({ page: 0 }).expect(400);
    await api()
      .get('/api/v1/trips/search')
      .query({
        originCityId: 2_147_483_647,
        destinationCityId: LYON_CITY_ID,
      })
      .expect(400);
  });

  it('filters full-bag search by selected types using OR semantics', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const departureAt = new Date(Date.now() + 2 * 24 * 60 * 60 * 1_000);
    const date = departureAt.toISOString().slice(0, 10);
    const hold = await createTrip(users.verified.id, { departureAt });
    await prisma.tripLuggageOption.update({
      where: {
        tripId_luggageType: {
          tripId: hold.id,
          luggageType: LuggageType.HOLD,
        },
      },
      data: {
        pricingMode: LuggagePricingMode.FULL,
        maxGrams: 12_000,
        totalGrams: null,
        remainingGrams: null,
        pricePerBagCents: 4_000,
        pricePerKgCents: null,
      },
    });

    const cabin = await createTrip(users.other.id, {
      departureAt: new Date(departureAt.getTime() + 60_000),
    });
    await prisma.tripLuggageOption.create({
      data: {
        tripId: cabin.id,
        luggageType: LuggageType.CABIN,
        pricingMode: LuggagePricingMode.FULL,
        maxGrams: 10_000,
        pricePerBagCents: 5_000,
      },
    });
    const perKiloOnly = await createTrip(users.other.id, {
      departureAt: new Date(departureAt.getTime() + 120_000),
    });

    const result = await api()
      .get('/api/v1/trips/search')
      .query({
        originCityId: PARIS_CITY_ID,
        destinationCityId: LYON_CITY_ID,
        date,
        luggageTypes: 'HOLD,CABIN',
      })
      .expect(200);

    expect(result.body.data.map((trip: { id: string }) => trip.id)).toEqual([
      hold.id,
      cabin.id,
    ]);
    expect(result.body.data[0].luggageOptions).toEqual([
      expect.objectContaining({
        luggageType: LuggageType.HOLD,
        pricingMode: LuggagePricingMode.FULL,
      }),
    ]);
    expect(result.body.data[1].luggageOptions).toEqual([
      expect.objectContaining({
        luggageType: LuggageType.CABIN,
        pricingMode: LuggagePricingMode.FULL,
      }),
    ]);
    expect(
      result.body.data.some(
        (trip: { id: string }) => trip.id === perKiloOnly.id,
      ),
    ).toBe(false);
  });

  it('locks booked route data but permits safe option and capacity edits', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');
    const trip = await createTrip(users.verified.id);
    const localDeparture = trip.departureAt.toISOString().slice(0, 16);
    const localArrival = `${localDeparture.slice(0, 11)}18:00`;
    await prisma.trip.update({
      where: { id: trip.id },
      data: { arrivalLocalAt: localArrival, flightNumber: 'AF1234' },
    });
    const option = await prisma.tripLuggageOption.findUniqueOrThrow({
      where: {
        tripId_luggageType: {
          tripId: trip.id,
          luggageType: LuggageType.HOLD,
        },
      },
    });
    const conversationId = await createConversation(trip.id, users.other.id);
    const booking = await prisma.booking.create({
      data: {
        tripId: trip.id,
        senderId: users.other.id,
        conversationId,
        luggageOptionId: option.id,
        grams: 2_000,
        declaredValueCents: 0,
        transportAmountCents: 2_000,
        serviceFeeCents: 300,
        totalAmountCents: 2_300,
        expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1_000),
        status: BookingStatus.REQUESTED,
      },
    });
    const basePayload = {
      originCityId: trip.originCityId,
      destinationCityId: trip.destinationCityId,
      departureAt: trip.departureAt.toISOString(),
      departureLocalAt: localDeparture,
      arrivalLocalAt: localArrival,
      flightNumber: 'AF1234',
      instantBooking: false,
    };
    const currentHold = {
      luggageType: LuggageType.HOLD,
      pricingMode: LuggagePricingMode.PER_KILO,
      totalGrams: 10_000,
      pricePerKgCents: 1_000,
    };

    await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({
        ...basePayload,
        destinationCityId: MARSEILLE_CITY_ID,
        luggageOptions: [currentHold],
      })
      .expect(409);
    await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({
        ...basePayload,
        luggageOptions: [{ ...currentHold, totalGrams: 1_999 }],
      })
      .expect(409);
    await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({
        ...basePayload,
        luggageOptions: [
          {
            luggageType: LuggageType.CABIN,
            pricingMode: LuggagePricingMode.FULL,
            maxGrams: 10_000,
            pricePerBagCents: 5_000,
          },
        ],
      })
      .expect(409);

    const reduced = await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({
        ...basePayload,
        luggageOptions: [
          { ...currentHold, totalGrams: 2_000 },
          {
            luggageType: LuggageType.CABIN,
            pricingMode: LuggagePricingMode.FULL,
            maxGrams: 10_000,
            pricePerBagCents: 5_000,
          },
        ],
      })
      .expect(200);
    expect(
      reduced.body.luggageOptions.find(
        (item: { luggageType: LuggageType }) =>
          item.luggageType === LuggageType.HOLD,
      ),
    ).toMatchObject({ totalGrams: 2_000, remainingGrams: 2_000 });

    const updated = await api()
      .patch(`/api/v1/trips/${trip.id}`)
      .set('Authorization', `Bearer ${tokens.verified}`)
      .send({
        ...basePayload,
        luggageOptions: [
          { ...currentHold, totalGrams: 12_000, pricePerKgCents: 2_500 },
          {
            luggageType: LuggageType.CABIN,
            pricingMode: LuggagePricingMode.FULL,
            maxGrams: 10_000,
            pricePerBagCents: 5_000,
          },
        ],
      })
      .expect(200);

    expect(updated.body.luggageOptions).toHaveLength(2);
    expect(
      updated.body.luggageOptions.find(
        (item: { luggageType: LuggageType }) =>
          item.luggageType === LuggageType.HOLD,
      ),
    ).toMatchObject({ totalGrams: 12_000, remainingGrams: 12_000 });
    expect(
      await prisma.booking.findUniqueOrThrow({ where: { id: booking.id } }),
    ).toMatchObject({
      transportAmountCents: 2_000,
      serviceFeeCents: 300,
      totalAmountCents: 2_300,
    });
  });

  it('filters trips by their local departure date', async () => {
    const departureAt = new Date(Date.now() + 2 * 24 * 60 * 60 * 1_000);
    const utcDate = departureAt.toISOString().slice(0, 10);
    const localDate = new Date(
      new Date(`${utcDate}T00:00:00.000Z`).getTime() + 24 * 60 * 60 * 1_000,
    )
      .toISOString()
      .slice(0, 10);

    const localDateTrip = await createTrip(users.verified.id, {
      departureAt,
      departureLocalAt: `${localDate}T00:30`,
    });
    await createTrip(users.other.id, {
      departureAt,
      departureLocalAt: `${utcDate}T23:30`,
    });

    const result = await api()
      .get('/api/v1/trips/search')
      .query({
        originCityId: PARIS_CITY_ID,
        destinationCityId: LYON_CITY_ID,
        date: localDate,
        grams: 1_000,
      })
      .expect(200);

    expect(result.body.pagination.total).toBe(1);
    expect(result.body.data.map((trip: { id: string }) => trip.id)).toEqual([
      localDateTrip.id,
    ]);
  });

  it('returns public trip details and only the authenticated user’s own trips', async () => {
    const ownTrip = await createTrip(users.verified.id);
    await createTrip(users.other.id);

    const detail = await api().get(`/api/v1/trips/${ownTrip.id}`).expect(200);
    expect(detail.body.id).toBe(ownTrip.id);
    expect(detail.body.bookingFeeRateBasisPoints).toBe(
      Number(process.env.BOOKING_FEE_RATE_BASIS_POINTS ?? 1_500),
    );
    expect(detail.body.startingPriceCents).toBe(1_150);
    expect(detail.body).not.toHaveProperty('travelerId');
    expect(detail.body).not.toHaveProperty('email');
    expect(detail.body).not.toHaveProperty('identityStatus');
    expect(detail.body).not.toHaveProperty('flightNumber');
    expect(Object.keys(detail.body).sort()).toEqual(
      [
        'id',
        'originCity',
        'destinationCity',
        'originCityId',
        'destinationCityId',
        'departureAt',
        'departureLocalAt',
        'arrivalLocalAt',
        'totalGrams',
        'remainingGrams',
        'luggageType',
        'pricePerKgCents',
        'luggageOptions',
        'instantBooking',
        'status',
        'traveler',
        'bookingFeeRateBasisPoints',
        'startingPriceCents',
        'startingPriceOptionId',
        'searchPriceCents',
        'searchPriceOptionId',
      ].sort(),
    );
    expect(detail.body.traveler).toMatchObject({
      id: users.verified.id,
      identityVerified: true,
      rating: null,
      reviewCount: 0,
    });
    expect(detail.body.traveler).not.toHaveProperty('name');
    expect(detail.body.traveler).not.toHaveProperty('lastName');
    expect(detail.body.traveler).not.toHaveProperty('email');
    expect(detail.body.traveler).not.toHaveProperty('phone');
    expect(detail.body.traveler).not.toHaveProperty('flightNumber');
    expect(detail.body.traveler).toHaveProperty('firstName', 'Amina');
    expect(detail.body.traveler).toHaveProperty(
      'description',
      'Je voyage souvent.',
    );

    const publicProfile = await api()
      .get(`/api/v1/travelers/${users.verified.id}`)
      .expect(200);
    expect(publicProfile.body).toMatchObject({
      id: users.verified.id,
      firstName: 'Amina',
      description: 'Je voyage souvent.',
      identityVerified: true,
      profilePhotoAvailable: false,
      rating: null,
      reviewCount: 0,
    });
    expect(Object.keys(publicProfile.body).sort()).toEqual(
      [
        'id',
        'firstName',
        'description',
        'identityVerified',
        'profilePhotoAvailable',
        'rating',
        'reviewCount',
      ].sort(),
    );
    expect(publicProfile.body).not.toHaveProperty('name');
    expect(publicProfile.body).not.toHaveProperty('lastName');
    expect(publicProfile.body).not.toHaveProperty('email');
    expect(publicProfile.body).not.toHaveProperty('phone');
    await api().get(`/api/v1/travelers/${users.verified.id}/photo`).expect(404);

    await api().get('/api/v1/trips/not-a-uuid').expect(400);
    await api().get('/api/v1/me/trips').expect(401);

    const myTrips = await api()
      .get('/api/v1/me/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .expect(200);
    expect(
      myTrips.body.data.map((trip: { id: string }) => trip.id).sort(),
    ).toEqual([...verifiedTripIds].sort());
    expect(myTrips.body.summary).toEqual({
      realizedEarningsCents: 0,
      totalTrips: verifiedTripIds.length,
    });
  });

  it('counts only traveler trips and realized earnings after trip completion', async () => {
    if (!prisma) throw new Error('Prisma is not initialized.');

    const pastDeparture = new Date(Date.now() - 2 * 24 * 60 * 60 * 1_000);
    const pastTrip = await createTrip(users.verified.id, {
      departureAt: pastDeparture,
      pricePerKgCents: 1_250,
    });
    const cancelledPastTrip = await createTrip(users.verified.id, {
      departureAt: pastDeparture,
      status: TripStatus.CANCELLED,
      pricePerKgCents: 8_000,
    });
    const completedTrip = await createTrip(users.verified.id, {
      departureAt: pastDeparture,
      pricePerKgCents: 1_250,
    });
    const unfinishedTrip = await createTrip(users.verified.id, {
      departureAt: pastDeparture,
      pricePerKgCents: 1_500,
    });
    await createTrip(users.verified.id, {
      departureAt: pastDeparture,
      status: TripStatus.DRAFT,
    });
    const senderTrip = await createTrip(users.other.id, {
      departureAt: pastDeparture,
      pricePerKgCents: 4_000,
    });
    const pastConversationId = await createConversation(
      pastTrip.id,
      users.other.id,
    );
    const cancelledConversationId = await createConversation(
      cancelledPastTrip.id,
      users.other.id,
    );
    const completedConversationId = await createConversation(
      completedTrip.id,
      users.other.id,
    );
    const unfinishedConversationId = await createConversation(
      unfinishedTrip.id,
      users.other.id,
    );
    const senderConversationId = await createConversation(
      senderTrip.id,
      users.verified.id,
    );
    await prisma.booking.createMany({
      data: [
        {
          tripId: pastTrip.id,
          senderId: users.other.id,
          conversationId: pastConversationId,
          grams: 2_500,
          declaredValueCents: 0,
          expiresAt: pastDeparture,
          status: BookingStatus.ACCEPTED,
        },
        {
          tripId: pastTrip.id,
          senderId: users.other.id,
          conversationId: pastConversationId,
          grams: 1_000,
          declaredValueCents: 0,
          expiresAt: pastDeparture,
          status: BookingStatus.CANCELLED,
        },
        {
          tripId: completedTrip.id,
          senderId: users.other.id,
          conversationId: completedConversationId,
          grams: 2_500,
          declaredValueCents: 0,
          deliveredAt: pastDeparture,
          status: BookingStatus.DELIVERED,
        },
        {
          tripId: unfinishedTrip.id,
          senderId: users.other.id,
          conversationId: unfinishedConversationId,
          grams: 1_000,
          declaredValueCents: 0,
          deliveredAt: pastDeparture,
          status: BookingStatus.DELIVERED,
        },
        {
          tripId: unfinishedTrip.id,
          senderId: users.other.id,
          conversationId: unfinishedConversationId,
          grams: 1_000,
          declaredValueCents: 0,
          expiresAt: pastDeparture,
          status: BookingStatus.ACCEPTED,
        },
        {
          tripId: cancelledPastTrip.id,
          senderId: users.other.id,
          conversationId: cancelledConversationId,
          grams: 1_000,
          declaredValueCents: 0,
          expiresAt: pastDeparture,
          status: BookingStatus.ACCEPTED,
        },
        {
          tripId: senderTrip.id,
          senderId: users.verified.id,
          conversationId: senderConversationId,
          grams: 1_000,
          declaredValueCents: 0,
          deliveredAt: pastDeparture,
          status: BookingStatus.DELIVERED,
        },
      ],
    });

    const past = await api()
      .get('/api/v1/me/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .query({ filter: 'PAST' })
      .expect(200);
    expect(past.body.data.map((trip: { id: string }) => trip.id)).not.toContain(
      pastTrip.id,
    );
    expect(past.body.data.map((trip: { id: string }) => trip.id)).not.toContain(
      cancelledPastTrip.id,
    );
    expect(past.body.data.map((trip: { id: string }) => trip.id)).toContain(
      completedTrip.id,
    );
    expect(past.body.data.map((trip: { id: string }) => trip.id)).not.toContain(
      unfinishedTrip.id,
    );
    expect(past.body.summary.realizedEarningsCents).toBe(3_125);
    expect(past.body.summary.totalTrips).toBe(verifiedTripIds.length - 2);

    const cancelled = await api()
      .get('/api/v1/me/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .query({ filter: 'CANCELLED' })
      .expect(200);
    expect(
      cancelled.body.data.map((trip: { id: string }) => trip.id),
    ).toContain(cancelledPastTrip.id);
    await api()
      .get('/api/v1/me/trips')
      .set('Authorization', `Bearer ${tokens.verified}`)
      .query({ filter: 'INVALID' })
      .expect(400);
  });

  it('allows cancellation until pickup and notifies affected senders', async () => {
    if (!prisma) {
      throw new Error(
        'The trips integration test database is not initialized.',
      );
    }

    const cancellable = await createTrip(users.verified.id);
    const cancellableConversationId = await createConversation(
      cancellable.id,
      users.other.id,
    );
    const pendingBooking = await prisma.booking.create({
      data: {
        tripId: cancellable.id,
        senderId: users.other.id,
        conversationId: cancellableConversationId,
        grams: 2_000,
        declaredValueCents: 0,
        expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1_000),
        status: BookingStatus.REQUESTED,
      },
    });
    await api()
      .post(`/api/v1/trips/${cancellable.id}/cancel`)
      .set('Authorization', `Bearer ${tokens.other}`)
      .expect(403);

    const cancelled = await api()
      .post(`/api/v1/trips/${cancellable.id}/cancel`)
      .set('Authorization', `Bearer ${tokens.verified}`)
      .expect(200);
    expect(cancelled.body).toMatchObject({
      trip: { status: TripStatus.CANCELLED },
      affectedPeople: 1,
    });
    expect(
      (
        await prisma.booking.findUniqueOrThrow({
          where: { id: pendingBooking.id },
        })
      ).status,
    ).toBe(BookingStatus.CANCELLED);
    expect(
      await prisma.message.findMany({
        where: { conversationId: cancellableConversationId },
        select: { content: true },
      }),
    ).toEqual([
      {
        content:
          'Le voyageur a annulé ce trajet. Votre demande ou réservation a été annulée.',
      },
    ]);

    const acceptedTrip = await createTrip(users.verified.id);
    const acceptedConversationId = await createConversation(
      acceptedTrip.id,
      users.other.id,
    );
    await prisma.booking.create({
      data: {
        tripId: acceptedTrip.id,
        senderId: users.other.id,
        conversationId: acceptedConversationId,
        grams: 2_000,
        declaredValueCents: 0,
        expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1_000),
        status: BookingStatus.ACCEPTED,
      },
    });

    const acceptedCancellation = await api()
      .post(`/api/v1/trips/${acceptedTrip.id}/cancel`)
      .set('Authorization', `Bearer ${tokens.verified}`)
      .expect(200);
    expect(
      (
        await prisma.trip.findUniqueOrThrow({
          where: { id: acceptedTrip.id },
        })
      ).status,
    ).toBe(TripStatus.CANCELLED);
    expect(acceptedCancellation.body.affectedPeople).toBe(1);

    const pickedUpTrip = await createTrip(users.verified.id);
    const pickedUpConversation = await createConversation(
      pickedUpTrip.id,
      users.other.id,
    );
    await prisma.booking.create({
      data: {
        tripId: pickedUpTrip.id,
        senderId: users.other.id,
        conversationId: pickedUpConversation,
        grams: 2_000,
        declaredValueCents: 0,
        expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1_000),
        status: BookingStatus.PICKED_UP,
      },
    });
    await api()
      .post(`/api/v1/trips/${pickedUpTrip.id}/cancel`)
      .set('Authorization', `Bearer ${tokens.verified}`)
      .expect(409);
  });

  it('serializes cancellation with a concurrent booking acceptance', async () => {
    if (!prisma || !bookings) {
      throw new Error(
        'The trips integration test dependencies are not initialized.',
      );
    }

    const trip = await createTrip(users.verified.id);
    const conversationId = await createConversation(trip.id, users.other.id);
    const booking = await prisma.booking.create({
      data: {
        tripId: trip.id,
        senderId: users.other.id,
        conversationId,
        grams: 2_000,
        declaredValueCents: 0,
        expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1_000),
        status: BookingStatus.REQUESTED,
      },
    });

    const outcomes = await Promise.allSettled([
      api()
        .post(`/api/v1/trips/${trip.id}/cancel`)
        .set('Authorization', `Bearer ${tokens.verified}`)
        .expect(200),
      bookings.accept({ bookingId: booking.id, travelerId: users.verified.id }),
    ]);

    const tripAfterRace = await prisma.trip.findUniqueOrThrow({
      where: { id: trip.id },
    });
    const bookingAfterRace = await prisma.booking.findUniqueOrThrow({
      where: { id: booking.id },
    });

    if (tripAfterRace.status === TripStatus.CANCELLED) {
      expect(outcomes[0].status).toBe('fulfilled');
      expect(['fulfilled', 'rejected']).toContain(outcomes[1].status);
      expect(bookingAfterRace.status).toBe(BookingStatus.CANCELLED);
      expect(tripAfterRace.remainingGrams).toBe(trip.totalGrams);
    } else {
      expect(outcomes[0].status).toBe('rejected');
      expect(outcomes[1].status).toBe('fulfilled');
      expect(tripAfterRace.status).toBe(TripStatus.PUBLISHED);
      expect(bookingAfterRace.status).toBe(BookingStatus.ACCEPTED);
      expect(tripAfterRace.remainingGrams).toBe(
        trip.totalGrams - booking.grams,
      );
    }
  });
});
