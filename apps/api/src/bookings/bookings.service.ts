import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
} from '@nestjs/common';
import { BookingStatus, UserIdentityStatus, TripStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';

const MAX_GRAMS = 2_147_483_647;

export interface RequestBookingInput {
  tripId: string;
  senderId: string;
  grams: number;
}

export interface AcceptBookingInput {
  bookingId: string;
  travelerId: string;
}

@Injectable()
export class BookingsService {
  constructor(private readonly prisma: PrismaService) {}

  async request(input: RequestBookingInput) {
    if (
      !Number.isSafeInteger(input.grams) ||
      input.grams <= 0 ||
      input.grams > MAX_GRAMS
    ) {
      throw new BadRequestException('grams must be a positive whole number.');
    }

    return this.prisma.$transaction(async (transaction) => {
      const lockedTrips = await transaction.$queryRaw<Array<{ id: string }>>`
        SELECT id
        FROM trips
        WHERE id = ${input.tripId}::uuid
          AND status = ${TripStatus.PUBLISHED}::"TripStatus"
        FOR SHARE
      `;

      if (lockedTrips.length !== 1) {
        throw new ConflictException('The trip is unavailable.');
      }

      const sender = await transaction.user.findUnique({
        where: { id: input.senderId },
        select: { identityStatus: true },
      });

      if (!sender || sender.identityStatus !== UserIdentityStatus.VERIFIED) {
        throw new ForbiddenException(
          'Identity verification is required to request a booking.',
        );
      }

      const trip = await transaction.trip.findFirst({
        where: {
          id: input.tripId,
          status: TripStatus.PUBLISHED,
          travelerId: { not: input.senderId },
        },
        select: { id: true },
      });

      if (!trip) {
        throw new ConflictException('The trip is unavailable.');
      }

      return transaction.booking.create({
        data: {
          tripId: trip.id,
          senderId: input.senderId,
          grams: input.grams,
          status: BookingStatus.REQUESTED,
        },
      });
    });
  }

  async accept(input: AcceptBookingInput) {
    return this.prisma.$transaction(
      async (transaction) => {
        const request = await transaction.booking.findUnique({
          where: { id: input.bookingId },
          select: { tripId: true },
        });

        if (!request) {
          throw new ForbiddenException(
            'Only the trip traveler can accept this booking.',
          );
        }

        await transaction.$queryRaw<Array<{ id: string }>>`
          SELECT id
          FROM trips
          WHERE id = ${request.tripId}::uuid
          FOR UPDATE
        `;

        const booking = await transaction.booking.findUnique({
          where: { id: input.bookingId },
          select: {
            id: true,
            grams: true,
            status: true,
            tripId: true,
            trip: { select: { travelerId: true } },
          },
        });

        if (!booking || booking.trip.travelerId !== input.travelerId) {
          throw new ForbiddenException(
            'Only the trip traveler can accept this booking.',
          );
        }

        if (booking.status !== BookingStatus.REQUESTED) {
          throw new ConflictException(
            'The booking is no longer awaiting a decision.',
          );
        }

        const claimed = await transaction.booking.updateMany({
          where: { id: booking.id, status: BookingStatus.REQUESTED },
          data: { status: BookingStatus.ACCEPTED },
        });

        if (claimed.count !== 1) {
          throw new ConflictException(
            'The booking is no longer awaiting a decision.',
          );
        }

        const capacity = await transaction.trip.updateMany({
          where: {
            id: booking.tripId,
            travelerId: input.travelerId,
            status: TripStatus.PUBLISHED,
            remainingGrams: { gte: booking.grams },
          },
          data: { remainingGrams: { decrement: booking.grams } },
        });

        if (capacity.count !== 1) {
          throw new ConflictException(
            'The trip is unavailable or does not have enough capacity.',
          );
        }

        return transaction.booking.findUniqueOrThrow({
          where: { id: booking.id },
        });
      },
      { maxWait: 10_000, timeout: 10_000 },
    );
  }
}
