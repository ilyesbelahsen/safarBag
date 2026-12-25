import { ConflictException, ForbiddenException } from '@nestjs/common';
import {
  BookingStatus,
  Prisma,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { BookingsService } from './bookings.service.js';

describe('BookingsService', () => {
  const input = {
    tripId: '4c16d7df-c181-4f36-96f3-76a42cebe08a',
    senderId: '517e34d6-b130-4155-8994-d3bd05350fb3',
    travelerId: 'dbe9927e-7815-4222-9c62-f7e094b2b28f',
    bookingId: '67e4501d-9aab-4d76-a81d-d362b367cde7',
    grams: 2_500,
  };

  function setup({
    identityStatus = UserIdentityStatus.VERIFIED,
    tripAvailable = true,
    bookingStatus = BookingStatus.REQUESTED,
    bookingTravelerId = input.travelerId,
    capacityCount = 1,
  }: {
    identityStatus?: UserIdentityStatus;
    tripAvailable?: boolean;
    bookingStatus?: BookingStatus;
    bookingTravelerId?: string;
    capacityCount?: number;
  } = {}) {
    const userFindUnique = vi.fn().mockResolvedValue({ identityStatus });
    const tripFindFirst = vi
      .fn()
      .mockResolvedValue(tripAvailable ? { id: input.tripId } : null);
    const bookingFindUnique = vi.fn().mockResolvedValue({
      id: input.bookingId,
      grams: input.grams,
      status: bookingStatus,
      tripId: input.tripId,
      trip: { travelerId: bookingTravelerId },
    });
    const bookingUpdateMany = vi.fn().mockResolvedValue({ count: 1 });
    const bookingCreate = vi.fn().mockResolvedValue({
      id: input.bookingId,
      tripId: input.tripId,
      senderId: input.senderId,
      grams: input.grams,
      status: BookingStatus.REQUESTED,
    });
    const tripUpdateMany = vi.fn().mockResolvedValue({ count: capacityCount });
    const queryRaw = vi.fn().mockResolvedValue([{ id: input.tripId }]);
    const bookingFindUniqueOrThrow = vi.fn().mockResolvedValue({
      id: input.bookingId,
      status: BookingStatus.ACCEPTED,
    });
    const transactionClient = {
      $queryRaw: queryRaw,
      user: { findUnique: userFindUnique },
      trip: { findFirst: tripFindFirst, updateMany: tripUpdateMany },
      booking: {
        findUnique: bookingFindUnique,
        findUniqueOrThrow: bookingFindUniqueOrThrow,
        updateMany: bookingUpdateMany,
        create: bookingCreate,
      },
    };
    const transaction = vi.fn(
      (callback: (transaction: Prisma.TransactionClient) => Promise<unknown>) =>
        callback(transactionClient as unknown as Prisma.TransactionClient),
    );
    const prisma = {
      $transaction: transaction,
    } as unknown as PrismaService;

    return {
      service: new BookingsService(prisma),
      transaction,
      tripFindFirst,
      tripUpdateMany,
      bookingCreate,
      bookingFindUnique,
      bookingUpdateMany,
      bookingFindUniqueOrThrow,
    };
  }

  it('creates a request without reserving trip capacity', async () => {
    const { service, tripFindFirst, tripUpdateMany, bookingCreate } = setup();

    await service.request(input);

    expect(tripFindFirst).toHaveBeenCalledWith({
      where: {
        id: input.tripId,
        status: TripStatus.PUBLISHED,
        travelerId: { not: input.senderId },
      },
      select: { id: true },
    });
    expect(tripUpdateMany).not.toHaveBeenCalled();
    expect(bookingCreate).toHaveBeenCalledWith({
      data: {
        tripId: input.tripId,
        senderId: input.senderId,
        grams: input.grams,
        status: BookingStatus.REQUESTED,
      },
    });
  });

  it('requires verified identity before creating a request', async () => {
    const { service, tripFindFirst } = setup({
      identityStatus: UserIdentityStatus.PENDING,
    });

    await expect(service.request(input)).rejects.toBeInstanceOf(
      ForbiddenException,
    );
    expect(tripFindFirst).not.toHaveBeenCalled();
  });

  it('rejects requests for an unavailable trip', async () => {
    const { service, bookingCreate } = setup({ tripAvailable: false });

    await expect(service.request(input)).rejects.toBeInstanceOf(
      ConflictException,
    );
    expect(bookingCreate).not.toHaveBeenCalled();
  });

  it('rejects non-positive or non-integer weights before opening a transaction', async () => {
    const { service, transaction } = setup();

    await expect(service.request({ ...input, grams: 0 })).rejects.toThrow();
    await expect(service.request({ ...input, grams: 1.5 })).rejects.toThrow();
    await expect(
      service.request({ ...input, grams: Number.MAX_SAFE_INTEGER }),
    ).rejects.toThrow();
    expect(transaction).not.toHaveBeenCalled();
  });

  it('claims the request and decrements capacity when its traveler accepts', async () => {
    const {
      service,
      bookingUpdateMany,
      tripUpdateMany,
      bookingFindUniqueOrThrow,
    } = setup();

    await service.accept({
      bookingId: input.bookingId,
      travelerId: input.travelerId,
    });

    expect(bookingUpdateMany).toHaveBeenCalledWith({
      where: { id: input.bookingId, status: BookingStatus.REQUESTED },
      data: { status: BookingStatus.ACCEPTED },
    });
    expect(tripUpdateMany).toHaveBeenCalledWith({
      where: {
        id: input.tripId,
        travelerId: input.travelerId,
        status: TripStatus.PUBLISHED,
        remainingGrams: { gte: input.grams },
      },
      data: { remainingGrams: { decrement: input.grams } },
    });
    expect(bookingFindUniqueOrThrow).toHaveBeenCalledWith({
      where: { id: input.bookingId },
    });
  });

  it('does not let a non-traveler accept a booking', async () => {
    const { service, bookingUpdateMany, tripUpdateMany } = setup({
      bookingTravelerId: '9c8a4d3f-5ae6-4bbf-8347-52ecbc5c716f',
    });

    await expect(
      service.accept({
        bookingId: input.bookingId,
        travelerId: input.travelerId,
      }),
    ).rejects.toBeInstanceOf(ForbiddenException);
    expect(bookingUpdateMany).not.toHaveBeenCalled();
    expect(tripUpdateMany).not.toHaveBeenCalled();
  });

  it('does not decrement capacity when it cannot be reserved', async () => {
    const { service, tripUpdateMany } = setup({ capacityCount: 0 });

    await expect(
      service.accept({
        bookingId: input.bookingId,
        travelerId: input.travelerId,
      }),
    ).rejects.toBeInstanceOf(ConflictException);
    expect(tripUpdateMany).toHaveBeenCalled();
  });

  it('does not accept a request that is no longer pending', async () => {
    const { service, bookingUpdateMany, tripUpdateMany } = setup({
      bookingStatus: BookingStatus.REJECTED,
    });

    await expect(
      service.accept({
        bookingId: input.bookingId,
        travelerId: input.travelerId,
      }),
    ).rejects.toBeInstanceOf(ConflictException);
    expect(bookingUpdateMany).not.toHaveBeenCalled();
    expect(tripUpdateMany).not.toHaveBeenCalled();
  });
});
