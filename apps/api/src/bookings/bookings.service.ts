import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  BookingStatus,
  ParcelCategory,
  Prisma,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { MessagesService } from '../messages/messages.service.js';
import { BookingExpirationService } from './booking-expiration.service.js';
import {
  DELIVERY_CODE_MAX_ATTEMPTS,
  DELIVERY_CODE_MAX_SUCCESSFUL_SENDS,
} from './delivery-code.constants.js';
import { CreateBookingDto } from './dto/create-booking.dto.js';
import { ListBookingsDto } from './dto/list-bookings.dto.js';
import {
  bookingFeeRateBasisPoints,
  calculateBookingAmounts,
} from '../config/booking-pricing.js';

const MAX_GRAMS = 2_147_483_647;
const MAX_DECLARED_VALUE_CENTS = 30_000;
const REQUEST_EXPIRATION_MS = 24 * 60 * 60 * 1_000;

const BOOKING_INCLUDE = {
  parcelItems: {
    select: {
      id: true,
      description: true,
      category: true,
      declaredValueCents: true,
    },
    orderBy: { createdAt: 'asc' },
  },
  recipient: {
    select: { name: true, email: true, phone: true },
  },
  trip: {
    select: {
      travelerId: true,
      originCity: true,
      destinationCity: true,
      originCityId: true,
      destinationCityId: true,
      departureAt: true,
      instantBooking: true,
      luggageType: true,
      pricePerKgCents: true,
    },
  },
  sender: {
    select: {
      id: true,
      firstName: true,
      name: true,
      description: true,
      identityStatus: true,
      photoContentType: true,
      deletedAt: true,
    },
  },
  deliveryCode: {
    select: {
      failedAttempts: true,
      successfulSends: true,
      expiresAt: true,
    },
  },
} satisfies Prisma.BookingInclude;

const ALWAYS_PROHIBITED_CATEGORIES = new Set<ParcelCategory>([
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
]);

type BookingWithDetails = Prisma.BookingGetPayload<{
  include: typeof BOOKING_INCLUDE;
}>;

@Injectable()
export class BookingsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly expiration: BookingExpirationService,
    private readonly messages: MessagesService,
    private readonly config: ConfigService,
  ) {}

  async request(senderId: string, input: CreateBookingDto) {
    if (
      !Number.isSafeInteger(input.grams) ||
      input.grams <= 0 ||
      input.grams > MAX_GRAMS
    ) {
      throw new BadRequestException('grams must be a positive whole number.');
    }
    if (!input.recipient.email) {
      throw new BadRequestException(
        'The recipient must have an e-mail address.',
      );
    }

    const declaredValueCents = input.items.reduce(
      (total, item) => total + item.declaredValueCents,
      0,
    );
    if (declaredValueCents > MAX_DECLARED_VALUE_CENTS) {
      throw new BadRequestException(
        'The total declared value cannot exceed 300 euros.',
      );
    }
    if (
      input.items.some((item) =>
        ALWAYS_PROHIBITED_CATEGORIES.has(item.category),
      )
    ) {
      throw new BadRequestException(
        'The declared parcel contains a prohibited category.',
      );
    }

    const now = new Date();

    return this.prisma.$transaction(
      async (transaction) => {
        const activeSender = await transaction.$queryRaw<Array<{ id: string }>>`
        SELECT id FROM users
        WHERE id = ${senderId}::uuid AND deleted_at IS NULL
        FOR SHARE
      `;
        if (activeSender.length !== 1) {
          throw new ForbiddenException('The sender account is unavailable.');
        }

        const lockedTrips = await transaction.$queryRaw<Array<{ id: string }>>`
        SELECT id
        FROM trips
        WHERE id = ${input.tripId}::uuid
          AND status = ${TripStatus.PUBLISHED}::"TripStatus"
        FOR UPDATE
      `;
        if (lockedTrips.length !== 1) {
          throw new ConflictException('The trip is unavailable.');
        }

        const [sender, trip] = await Promise.all([
          transaction.user.findUnique({
            where: { id: senderId },
            select: { identityStatus: true },
          }),
          transaction.trip.findUnique({
            where: { id: input.tripId },
            select: {
              travelerId: true,
              departureAt: true,
              remainingGrams: true,
              luggageType: true,
              pricePerKgCents: true,
              instantBooking: true,
              status: true,
              traveler: { select: { identityStatus: true } },
            },
          }),
        ]);

        if (!sender || sender.identityStatus !== UserIdentityStatus.VERIFIED) {
          throw new ForbiddenException(
            'Identity verification is required to request a booking.',
          );
        }
        if (
          !trip ||
          trip.status !== TripStatus.PUBLISHED ||
          trip.travelerId === senderId
        ) {
          throw new ConflictException('The trip is unavailable.');
        }
        if (trip.traveler.identityStatus !== UserIdentityStatus.VERIFIED) {
          throw new ForbiddenException(
            'The traveler must have verified their identity.',
          );
        }
        if (trip.departureAt <= now) {
          throw new ConflictException('The trip departure date has passed.');
        }
        if (trip.remainingGrams < input.grams) {
          throw new ConflictException(
            'The trip does not have enough remaining capacity.',
          );
        }
        const bookingAmounts = calculateBookingAmounts(
          trip.pricePerKgCents,
          input.grams,
          bookingFeeRateBasisPoints(this.config),
        );
        if (
          trip.luggageType === 'HOLD' &&
          input.items.some((item) => item.category === ParcelCategory.BATTERIES)
        ) {
          throw new BadRequestException(
            'Batteries are prohibited in checked luggage.',
          );
        }

        const conversation = await this.messages.getOrCreateForBooking(
          transaction,
          input.tripId,
          senderId,
          trip.travelerId,
        );

        const instantBooking = trip.instantBooking;
        if (instantBooking) {
          const capacity = await transaction.trip.updateMany({
            where: {
              id: input.tripId,
              status: TripStatus.PUBLISHED,
              remainingGrams: { gte: input.grams },
            },
            data: { remainingGrams: { decrement: input.grams } },
          });
          if (capacity.count !== 1) {
            throw new ConflictException(
              'The trip is unavailable or does not have enough capacity.',
            );
          }
        }

        const booking = await transaction.booking.create({
          data: {
            tripId: input.tripId,
            senderId,
            conversationId: conversation.id,
            grams: input.grams,
            declaredValueCents,
            ...bookingAmounts,
            status: instantBooking
              ? BookingStatus.ACCEPTED
              : BookingStatus.REQUESTED,
            expiresAt: instantBooking
              ? null
              : new Date(now.getTime() + REQUEST_EXPIRATION_MS),
            parcelItems: {
              create: input.items.map((item) => ({
                description: item.description,
                category: item.category,
                declaredValueCents: item.declaredValueCents,
              })),
            },
            recipient: {
              create: {
                name: input.recipient.name,
                email: input.recipient.email,
                phone: input.recipient.phone,
              },
            },
          },
          include: BOOKING_INCLUDE,
        });

        if (input.message) {
          await this.messages.createBookingRequestMessage(
            transaction,
            conversation.id,
            senderId,
            trip.travelerId,
            input.message,
          );
        }

        return this.toParticipantView(booking);
      },
      { maxWait: 10_000, timeout: 10_000 },
    );
  }

  async activitySummary(userId: string) {
    const now = new Date();
    const [pendingBookingRequests, unseenBookingResponses, unreadMessages] =
      await Promise.all([
        this.prisma.booking.count({
          where: {
            status: BookingStatus.REQUESTED,
            expiresAt: { gt: now },
            trip: { travelerId: userId },
          },
        }),
        this.prisma.booking.count({
          where: {
            senderId: userId,
            senderViewedAt: null,
            status: { not: BookingStatus.REQUESTED },
          },
        }),
        this.messages.unreadCount(userId),
      ]);

    return {
      pendingBookingRequests,
      unseenBookingResponses,
      unreadMessages,
    };
  }

  async markSentResponsesSeen(senderId: string, bookingIds: string[]) {
    if (bookingIds.length === 0) return { updatedCount: 0 };
    const result = await this.prisma.booking.updateMany({
      where: {
        id: { in: bookingIds },
        senderId,
        senderViewedAt: null,
        status: { not: BookingStatus.REQUESTED },
      },
      data: { senderViewedAt: new Date() },
    });
    return { updatedCount: result.count };
  }

  async findSent(senderId: string, pagination: ListBookingsDto) {
    await this.expiration.expireSentBookingsIfDue(senderId);
    const where: Prisma.BookingWhereInput = { senderId };
    return this.findPage(where, pagination);
  }

  async findReceived(travelerId: string, pagination: ListBookingsDto) {
    await this.expiration.expireReceivedBookingsIfDue(travelerId);
    const where: Prisma.BookingWhereInput = { trip: { travelerId } };
    return this.findPage(where, pagination);
  }

  async findById(id: string, userId: string) {
    await this.expiration.expireBookingIfDue(id);
    const booking = await this.prisma.booking.findUnique({
      where: { id },
      include: BOOKING_INCLUDE,
    });

    if (!booking) {
      throw new NotFoundException('Booking not found.');
    }
    this.assertParticipant(booking, userId);
    return this.toParticipantView(booking);
  }

  async accept(id: string, travelerId: string) {
    await this.expiration.expireBookingIfDue(id);

    const booking = await this.prisma.$transaction(
      async (transaction) => {
        const initial = await transaction.booking.findUnique({
          where: { id },
          select: { tripId: true },
        });
        if (!initial) {
          throw new NotFoundException('Booking not found.');
        }

        const activeTraveler = await transaction.$queryRaw<
          Array<{ id: string }>
        >`
            SELECT id FROM users
            WHERE id = ${travelerId}::uuid AND deleted_at IS NULL
            FOR SHARE
          `;
        if (activeTraveler.length !== 1) {
          throw new ForbiddenException('The traveler account is unavailable.');
        }

        await this.lockTrip(transaction, initial.tripId);

        const current = await transaction.booking.findUnique({
          where: { id },
          include: {
            trip: {
              select: {
                travelerId: true,
                status: true,
                remainingGrams: true,
                traveler: { select: { identityStatus: true } },
              },
            },
            sender: { select: { identityStatus: true } },
          },
        });
        if (!current) {
          throw new NotFoundException('Booking not found.');
        }
        if (current.trip.travelerId !== travelerId) {
          throw new ForbiddenException(
            'Only the trip traveler can accept this booking.',
          );
        }
        if (
          current.trip.traveler.identityStatus !==
            UserIdentityStatus.VERIFIED ||
          current.sender.identityStatus !== UserIdentityStatus.VERIFIED
        ) {
          throw new ForbiddenException(
            'Both the traveler and sender must have verified their identity.',
          );
        }
        if (current.status !== BookingStatus.REQUESTED) {
          throw new ConflictException(
            'Only a pending booking can be accepted.',
          );
        }
        if (!current.expiresAt || current.expiresAt <= new Date()) {
          await transaction.booking.updateMany({
            where: { id, status: BookingStatus.REQUESTED },
            data: { status: BookingStatus.EXPIRED },
          });
          return null;
        }

        const claimed = await transaction.booking.updateMany({
          where: {
            id,
            status: BookingStatus.REQUESTED,
            expiresAt: { gt: new Date() },
          },
          data: {
            status: BookingStatus.ACCEPTED,
            senderViewedAt: null,
          },
        });
        if (claimed.count !== 1) {
          throw new ConflictException(
            'The booking is no longer awaiting a decision.',
          );
        }

        const capacity = await transaction.trip.updateMany({
          where: {
            id: current.tripId,
            travelerId,
            status: TripStatus.PUBLISHED,
            remainingGrams: { gte: current.grams },
          },
          data: { remainingGrams: { decrement: current.grams } },
        });
        if (capacity.count !== 1) {
          throw new ConflictException(
            'The trip is unavailable or does not have enough capacity.',
          );
        }

        return transaction.booking.findUniqueOrThrow({
          where: { id },
          include: BOOKING_INCLUDE,
        });
      },
      { maxWait: 10_000, timeout: 10_000 },
    );

    if (!booking) {
      throw new ConflictException(
        'The booking expired before it was accepted.',
      );
    }
    return this.toParticipantView(booking);
  }

  async reject(id: string, travelerId: string) {
    await this.expiration.expireBookingIfDue(id);

    const booking = await this.prisma.$transaction(
      async (transaction) => {
        const initial = await transaction.booking.findUnique({
          where: { id },
          select: { tripId: true },
        });
        if (!initial) {
          throw new NotFoundException('Booking not found.');
        }

        await this.lockTrip(transaction, initial.tripId);

        const current = await transaction.booking.findUnique({
          where: { id },
          include: { trip: { select: { travelerId: true } } },
        });
        if (!current) {
          throw new NotFoundException('Booking not found.');
        }
        if (current.trip.travelerId !== travelerId) {
          throw new ForbiddenException(
            'Only the trip traveler can reject this booking.',
          );
        }
        if (current.status !== BookingStatus.REQUESTED) {
          throw new ConflictException(
            'Only a pending booking can be rejected.',
          );
        }
        if (!current.expiresAt || current.expiresAt <= new Date()) {
          await transaction.booking.updateMany({
            where: { id, status: BookingStatus.REQUESTED },
            data: { status: BookingStatus.EXPIRED },
          });
          return null;
        }

        const rejected = await transaction.booking.updateMany({
          where: {
            id,
            status: BookingStatus.REQUESTED,
            expiresAt: { gt: new Date() },
          },
          data: {
            status: BookingStatus.REJECTED,
            senderViewedAt: null,
          },
        });
        if (rejected.count !== 1) {
          throw new ConflictException(
            'The booking is no longer awaiting a decision.',
          );
        }
        return transaction.booking.findUniqueOrThrow({
          where: { id },
          include: BOOKING_INCLUDE,
        });
      },
      { maxWait: 10_000, timeout: 10_000 },
    );

    if (!booking) {
      throw new ConflictException(
        'The booking expired before it was rejected.',
      );
    }
    return this.toParticipantView(booking);
  }

  async cancel(id: string, userId: string) {
    await this.expiration.expireBookingIfDue(id);

    const booking = await this.prisma.$transaction(
      async (transaction) => {
        const initial = await transaction.booking.findUnique({
          where: { id },
          select: { tripId: true },
        });
        if (!initial) {
          throw new NotFoundException('Booking not found.');
        }

        await this.lockTrip(transaction, initial.tripId);

        const current = await transaction.booking.findUnique({
          where: { id },
          include: {
            trip: {
              select: { travelerId: true, totalGrams: true },
            },
          },
        });
        if (!current) {
          throw new NotFoundException('Booking not found.');
        }
        this.assertParticipant(current, userId);
        if (
          current.status !== BookingStatus.REQUESTED &&
          current.status !== BookingStatus.ACCEPTED
        ) {
          throw new ConflictException(
            'Only a pending or accepted booking can be cancelled.',
          );
        }
        if (
          current.status === BookingStatus.REQUESTED &&
          (!current.expiresAt || current.expiresAt <= new Date())
        ) {
          await transaction.booking.updateMany({
            where: { id, status: BookingStatus.REQUESTED },
            data: { status: BookingStatus.EXPIRED },
          });
          return null;
        }

        const cancelled = await transaction.booking.updateMany({
          where: {
            id,
            status: current.status,
            ...(current.status === BookingStatus.REQUESTED
              ? { expiresAt: { gt: new Date() } }
              : {}),
          },
          data: {
            status: BookingStatus.CANCELLED,
            senderViewedAt:
              current.trip.travelerId === userId ? null : new Date(),
          },
        });
        if (cancelled.count !== 1) {
          throw new ConflictException(
            'The booking can no longer be cancelled.',
          );
        }

        if (current.status === BookingStatus.ACCEPTED) {
          const restored = await transaction.trip.updateMany({
            where: {
              id: current.tripId,
              remainingGrams: {
                lte: current.trip.totalGrams - current.grams,
              },
            },
            data: { remainingGrams: { increment: current.grams } },
          });
          if (restored.count !== 1) {
            throw new ConflictException(
              'The trip capacity could not be restored safely.',
            );
          }
        }

        return transaction.booking.findUniqueOrThrow({
          where: { id },
          include: BOOKING_INCLUDE,
        });
      },
      { maxWait: 10_000, timeout: 10_000 },
    );

    if (!booking) {
      throw new ConflictException(
        'The booking expired before it was cancelled.',
      );
    }
    return this.toParticipantView(booking);
  }

  async refuseAtInspection(
    id: string,
    travelerId: string,
    refusalReason: string,
  ) {
    const reason = refusalReason.trim();
    if (!reason || reason.length > 1_000) {
      throw new BadRequestException(
        'A refusal reason of at most 1000 characters is required.',
      );
    }

    return this.prisma.$transaction(
      async (transaction) => {
        const initial = await transaction.booking.findUnique({
          where: { id },
          select: { tripId: true },
        });
        if (!initial) {
          throw new NotFoundException('Booking not found.');
        }

        await this.lockTrip(transaction, initial.tripId);

        const current = await transaction.booking.findUnique({
          where: { id },
          include: {
            trip: {
              select: { travelerId: true, totalGrams: true },
            },
          },
        });
        if (!current) {
          throw new NotFoundException('Booking not found.');
        }
        if (current.trip.travelerId !== travelerId) {
          throw new ForbiddenException(
            'Only the trip traveler can refuse a parcel at inspection.',
          );
        }
        if (current.status !== BookingStatus.ACCEPTED) {
          throw new ConflictException(
            'Only an accepted booking can be refused at inspection.',
          );
        }

        const refused = await transaction.booking.updateMany({
          where: { id, status: BookingStatus.ACCEPTED },
          data: {
            status: BookingStatus.REFUSED_AT_INSPECTION,
            inspectionRefusalReason: reason,
            senderViewedAt: null,
          },
        });
        if (refused.count !== 1) {
          throw new ConflictException(
            'The booking can no longer be refused at inspection.',
          );
        }

        const restored = await transaction.trip.updateMany({
          where: {
            id: current.tripId,
            remainingGrams: {
              lte: current.trip.totalGrams - current.grams,
            },
          },
          data: { remainingGrams: { increment: current.grams } },
        });
        if (restored.count !== 1) {
          throw new ConflictException(
            'The trip capacity could not be restored safely.',
          );
        }

        const booking = await transaction.booking.findUniqueOrThrow({
          where: { id },
          include: BOOKING_INCLUDE,
        });
        return this.toParticipantView(booking);
      },
      { maxWait: 10_000, timeout: 10_000 },
    );
  }

  private async findPage(
    where: Prisma.BookingWhereInput,
    pagination: ListBookingsDto,
  ) {
    const skip = (pagination.page - 1) * pagination.limit;
    const [total, bookings] = await this.prisma.$transaction([
      this.prisma.booking.count({ where }),
      this.prisma.booking.findMany({
        where,
        include: BOOKING_INCLUDE,
        orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
        skip,
        take: pagination.limit,
      }),
    ]);

    return {
      data: bookings.map((booking) => this.toParticipantView(booking)),
      pagination: {
        page: pagination.page,
        limit: pagination.limit,
        total,
        totalPages: Math.ceil(total / pagination.limit),
      },
    };
  }

  private toPublicSender(sender: BookingWithDetails['sender']) {
    const active = sender.deletedAt === null;
    const firstName =
      sender.firstName?.trim() || sender.name?.trim().split(/\s+/)[0] || null;
    return {
      id: sender.id,
      firstName: active ? firstName : null,
      description: active ? sender.description : null,
      identityVerified:
        active && sender.identityStatus === UserIdentityStatus.VERIFIED,
      profilePhotoAvailable: active && sender.photoContentType !== null,
    };
  }

  private assertParticipant(
    booking: Pick<BookingWithDetails, 'senderId'> & {
      trip: Pick<BookingWithDetails['trip'], 'travelerId'>;
    },
    userId: string,
  ): void {
    if (booking.senderId !== userId && booking.trip.travelerId !== userId) {
      throw new ForbiddenException(
        'Only the booking participants can access this booking.',
      );
    }
  }

  private toParticipantView(booking: BookingWithDetails) {
    const { travelerId: _travelerId, ...trip } = booking.trip;
    const { deliveryCode, sender, ...participantBooking } = booking;
    return {
      ...participantBooking,
      trip,
      sender: this.toPublicSender(sender),
      delivery: deliveryCode
        ? {
            attemptsRemaining: Math.max(
              0,
              DELIVERY_CODE_MAX_ATTEMPTS - deliveryCode.failedAttempts,
            ),
            sendsRemaining: Math.max(
              0,
              DELIVERY_CODE_MAX_SUCCESSFUL_SENDS - deliveryCode.successfulSends,
            ),
            expiresAt: deliveryCode.expiresAt,
          }
        : null,
    };
  }

  private async lockTrip(
    transaction: Prisma.TransactionClient,
    tripId: string,
  ): Promise<void> {
    await transaction.$queryRaw<Array<{ id: string }>>`
      SELECT id
      FROM trips
      WHERE id = ${tripId}::uuid
      FOR UPDATE
    `;
  }
}
