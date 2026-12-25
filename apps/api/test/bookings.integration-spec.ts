import 'dotenv/config';
import { ConflictException } from '@nestjs/common';
import {
  BookingStatus,
  LuggageType,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { PrismaService } from '../src/prisma/prisma.service.js';
import { BookingsService } from '../src/bookings/bookings.service.js';

describe('BookingsService PostgreSQL concurrency', () => {
  let prisma: PrismaService;
  let service: BookingsService;
  let travelerId: string | undefined;
  let tripId: string | undefined;
  const senderIds: string[] = [];

  beforeAll(async () => {
    if (!process.env.DATABASE_URL) {
      throw new Error(
        'DATABASE_URL is required. Copy .env.example to .env and start PostgreSQL.',
      );
    }

    prisma = new PrismaService();
    service = new BookingsService(prisma);
    await prisma.$connect();
  });

  afterAll(async () => {
    if (tripId) {
      await prisma.booking.deleteMany({ where: { tripId } });
      await prisma.trip.delete({ where: { id: tripId } });
    }

    const userIds = [...senderIds, ...(travelerId ? [travelerId] : [])];
    if (userIds.length > 0) {
      await prisma.user.deleteMany({ where: { id: { in: userIds } } });
    }

    await prisma.$disconnect();
  });

  it('accepts only one concurrent booking when their combined weight exceeds capacity', async () => {
    const traveler = await prisma.user.create({
      data: { identityStatus: UserIdentityStatus.VERIFIED },
    });
    travelerId = traveler.id;

    const firstSender = await prisma.user.create({
      data: { identityStatus: UserIdentityStatus.VERIFIED },
    });
    senderIds.push(firstSender.id);

    const secondSender = await prisma.user.create({
      data: { identityStatus: UserIdentityStatus.VERIFIED },
    });
    senderIds.push(secondSender.id);

    const trip = await prisma.trip.create({
      data: {
        travelerId: traveler.id,
        originCity: 'Paris',
        destinationCity: 'Test City',
        departureAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1_000),
        totalGrams: 10_000,
        remainingGrams: 10_000,
        luggageType: LuggageType.HOLD,
        pricePerKgCents: 1_000,
        status: TripStatus.PUBLISHED,
      },
    });
    tripId = trip.id;

    const firstBooking = await service.request({
      tripId: trip.id,
      senderId: firstSender.id,
      grams: 6_000,
    });
    const secondBooking = await service.request({
      tripId: trip.id,
      senderId: secondSender.id,
      grams: 6_000,
    });

    expect(
      (await prisma.trip.findUniqueOrThrow({ where: { id: trip.id } }))
        .remainingGrams,
    ).toBe(10_000);

    const results = await Promise.allSettled([
      service.accept({ bookingId: firstBooking.id, travelerId: traveler.id }),
      service.accept({ bookingId: secondBooking.id, travelerId: traveler.id }),
    ]);
    const fulfilled = results.filter((result) => result.status === 'fulfilled');
    const rejected = results.filter(
      (result): result is PromiseRejectedResult => result.status === 'rejected',
    );

    expect(fulfilled).toHaveLength(1);
    expect(rejected).toHaveLength(1);
    expect(rejected[0].reason).toBeInstanceOf(ConflictException);
    expect(
      (await prisma.trip.findUniqueOrThrow({ where: { id: trip.id } }))
        .remainingGrams,
    ).toBe(4_000);

    const bookings = await prisma.booking.findMany({
      where: { tripId: trip.id },
      select: { status: true },
    });
    expect(bookings.map(({ status }) => status).sort()).toEqual(
      [BookingStatus.ACCEPTED, BookingStatus.REQUESTED].sort(),
    );
  });
});
