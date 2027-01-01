import { ConfigService } from '@nestjs/config';
import { BookingStatus, TripStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';
import { TripsService } from './trips.service.js';

describe('TripsService my trips filters', () => {
  function createService() {
    const trip = {
      findMany: vi.fn().mockResolvedValue([]),
      count: vi.fn().mockResolvedValue(0),
    };
    const queryRaw = vi.fn().mockResolvedValue([{ total: 3_125n }]);
    const prisma = {
      trip,
      $queryRaw: queryRaw,
    } as unknown as PrismaService;
    return {
      service: new TripsService(
        prisma,
        new ConfigService(),
        {} as PushNotificationsService,
      ),
      trip,
      queryRaw,
    };
  }

  const unfinishedStatuses = [
    BookingStatus.REQUESTED,
    BookingStatus.ACCEPTED,
    BookingStatus.PAID,
    BookingStatus.PICKED_UP,
    BookingStatus.DISPUTED,
  ];

  it('keeps a past-departure trip upcoming while a booking is unfinished', async () => {
    const { service, trip } = createService();

    await service.findMyTrips('traveler-id', { filter: 'UPCOMING' });

    expect(trip.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          travelerId: 'traveler-id',
          status: {
            in: [TripStatus.PUBLISHED, TripStatus.PAUSED, TripStatus.COMPLETED],
          },
          OR: [
            { departureAt: { gte: expect.any(Date) } },
            { bookings: { some: { status: { in: unfinishedStatuses } } } },
          ],
        }),
      }),
    );
  });

  it('only moves a past-departure trip to past after all bookings finish', async () => {
    const { service, trip } = createService();

    await service.findMyTrips('traveler-id', { filter: 'PAST' });

    expect(trip.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          departureAt: { lt: expect.any(Date) },
          bookings: { none: { status: { in: unfinishedStatuses } } },
        }),
      }),
    );
  });

  it('counts eligible traveler trips and only sums earnings from completed ones', async () => {
    const { service, trip, queryRaw } = createService();

    const result = await service.findMyTrips('traveler-id', {
      filter: 'UPCOMING',
    });

    expect(trip.count).toHaveBeenCalledWith({
      where: {
        travelerId: 'traveler-id',
        status: {
          in: [TripStatus.PUBLISHED, TripStatus.PAUSED, TripStatus.COMPLETED],
        },
      },
    });
    const earningsQuery = queryRaw.mock.calls[0][0].join(' ');
    expect(earningsQuery).toContain("booking.status = 'DELIVERED'");
    expect(earningsQuery).toContain('NOT EXISTS');
    expect(result.summary).toEqual({
      realizedEarningsCents: 3_125,
      totalTrips: 0,
    });
  });
});

describe('TripsService public traveler profile', () => {
  const unfinishedStatuses = [
    BookingStatus.REQUESTED,
    BookingStatus.ACCEPTED,
    BookingStatus.PAID,
    BookingStatus.PICKED_UP,
    BookingStatus.DISPUTED,
  ];

  it('returns public summary fields without exposing birth date or contact data', async () => {
    vi.useFakeTimers();
    vi.setSystemTime(new Date('2027-04-10T12:00:00.000Z'));
    const travelerId = 'traveler-id';
    const user = {
      findFirst: vi.fn().mockResolvedValue({
        id: travelerId,
        firstName: 'Sam',
        name: 'Sam Traveler',
        birthDate: new Date('2000-04-10T00:00:00.000Z'),
        description: 'Hello',
        identityStatus: 'VERIFIED',
        photoContentType: null,
        emailVerifiedAt: new Date('2026-01-01T00:00:00.000Z'),
        phoneVerifiedAt: null,
        createdAt: new Date('2021-04-01T00:00:00.000Z'),
      }),
    };
    const trip = {
      count: vi.fn().mockResolvedValue(2),
    };
    const prisma = {
      user,
      trip,
      $queryRaw: vi
        .fn()
        .mockResolvedValue([
          { revieweeId: travelerId, ratingTotal: 13, reviewCount: 3 },
        ]),
    } as unknown as PrismaService;
    const service = new TripsService(
      prisma,
      new ConfigService(),
      {} as PushNotificationsService,
    );

    try {
      const result = await service.getPublicTraveler(travelerId);

      expect(result).toMatchObject({
        age: 27,
        emailVerified: true,
        phoneVerified: false,
        createdAt: new Date('2021-04-01T00:00:00.000Z'),
        completedTripCount: 2,
        rating: 13 / 3,
        reviewCount: 3,
      });
      expect(result).not.toHaveProperty('birthDate');
      expect(result).not.toHaveProperty('email');
      const eligibleStatuses = [
        TripStatus.PUBLISHED,
        TripStatus.PAUSED,
        TripStatus.COMPLETED,
      ];
      expect(trip.count).toHaveBeenCalledWith({
        where: {
          travelerId,
          status: { in: eligibleStatuses },
          departureAt: { lt: expect.any(Date) },
          bookings: {
            none: { status: { in: unfinishedStatuses } },
          },
        },
      });
    } finally {
      vi.useRealTimers();
    }
  });
});
