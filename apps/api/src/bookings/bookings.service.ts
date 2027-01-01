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
  LuggagePricingMode,
  LuggageType,
  ParcelCategory,
  Prisma,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { MessagesService } from '../messages/messages.service.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';
import {
  getPublicReviewSummaries,
  type PublicReviewSummary,
} from '../reviews/review-statistics.js';
import { BookingExpirationService } from './booking-expiration.service.js';
import {
  DELIVERY_CODE_MAX_ATTEMPTS,
  DELIVERY_CODE_MAX_SUCCESSFUL_SENDS,
} from './delivery-code.constants.js';
import {
  CreateBookingDto,
  CreateBookingLuggageLineDto,
  DeclaredParcelItemDto,
} from './dto/create-booking.dto.js';
import { ListBookingsDto } from './dto/list-bookings.dto.js';
import {
  bookingFeeRateBasisPoints,
  calculateLuggageBundleAmounts,
  LuggageBundleSelection,
} from '../config/booking-pricing.js';

const MAX_GRAMS = 2_147_483_647;
const MAX_DECLARED_VALUE_CENTS = 30_000;
const REQUEST_EXPIRATION_MS = 24 * 60 * 60 * 1_000;
const EMPTY_REVIEW_SUMMARY: PublicReviewSummary = {
  rating: null,
  reviewCount: 0,
};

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
      traveler: {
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
    },
  },
  luggageOption: {
    select: {
      id: true,
      luggageType: true,
      pricingMode: true,
      maxGrams: true,
      totalGrams: true,
      remainingGrams: true,
      pricePerBagCents: true,
      pricePerKgCents: true,
      isBooked: true,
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
  luggageLines: {
    orderBy: { createdAt: 'asc' },
    include: {
      parcelItems: {
        select: {
          id: true,
          description: true,
          category: true,
          declaredValueCents: true,
        },
        orderBy: { createdAt: 'asc' },
      },
      luggageOption: {
        select: {
          id: true,
          luggageType: true,
          pricingMode: true,
          maxGrams: true,
          totalGrams: true,
          remainingGrams: true,
          pricePerBagCents: true,
          pricePerKgCents: true,
          isBooked: true,
        },
      },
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
    private readonly pushNotifications: PushNotificationsService,
    private readonly config: ConfigService,
  ) {}

  async request(senderId: string, input: CreateBookingDto) {
    const isMultiLine = input.luggageLines !== undefined;
    if (!input.tripId) {
      throw new BadRequestException('A trip is required.');
    }
    if (
      !isMultiLine &&
      (!Number.isSafeInteger(input.grams) ||
        input.grams! <= 0 ||
        input.grams! > MAX_GRAMS ||
        !input.luggageOptionId ||
        !input.items?.length)
    ) {
      throw new BadRequestException('The luggage selection is invalid.');
    }
    if (
      isMultiLine &&
      (input.luggageLines!.length === 0 ||
        input.luggageLines!.length > 3 ||
        input.expectedTotalAmountCents === undefined)
    ) {
      throw new BadRequestException(
        'A quoted price and at least one luggage line are required.',
      );
    }
    const requestLines: Array<{
      luggageOptionId: string;
      luggageType?: LuggageType;
      pricingMode?: LuggagePricingMode;
      grams?: number;
      items: DeclaredParcelItemDto[];
    }> = isMultiLine
      ? input.luggageLines!.map((line) => ({ ...line }))
      : [
          {
            luggageOptionId: input.luggageOptionId!,
            grams: input.grams,
            items: input.items!,
          },
        ];
    if (
      new Set(requestLines.map((line) => line.luggageOptionId)).size !==
        requestLines.length ||
      (isMultiLine &&
        (new Set(requestLines.map((line) => line.luggageType)).size !==
          requestLines.length ||
          requestLines.some(
            (line) =>
              line.luggageType === undefined || line.pricingMode === undefined,
          )))
    ) {
      throw new BadRequestException('Each luggage type may be selected once.');
    }
    if (
      requestLines.some(
        (line) =>
          !line.items.length ||
          line.items.some(
            (item) =>
              !Number.isSafeInteger(item.declaredValueCents) ||
              item.declaredValueCents < 0 ||
              item.declaredValueCents > MAX_DECLARED_VALUE_CENTS,
          ),
      )
    ) {
      throw new BadRequestException('Every luggage line needs a declaration.');
    }
    if (!input.recipient?.email) {
      throw new BadRequestException(
        'The recipient must have an e-mail address.',
      );
    }

    const allItems = requestLines.flatMap((line) => line.items);
    const declaredValueCents = allItems.reduce(
      (total, item) => total + item.declaredValueCents,
      0,
    );
    if (declaredValueCents > MAX_DECLARED_VALUE_CENTS) {
      throw new BadRequestException(
        'The total declared value cannot exceed 300 euros.',
      );
    }
    if (
      allItems.some((item) => ALWAYS_PROHIBITED_CATEGORIES.has(item.category))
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
        WHERE id = ${senderId}::uuid
          AND deleted_at IS NULL AND suspended_at IS NULL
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
            select: { identityStatus: true, suspendedAt: true },
          }),
          transaction.trip.findUnique({
            where: { id: input.tripId },
            select: {
              travelerId: true,
              departureAt: true,
              instantBooking: true,
              status: true,
              luggageOptions: {
                where: {
                  id: { in: requestLines.map((line) => line.luggageOptionId) },
                },
                select: {
                  id: true,
                  luggageType: true,
                  pricingMode: true,
                  maxGrams: true,
                  totalGrams: true,
                  remainingGrams: true,
                  pricePerBagCents: true,
                  pricePerKgCents: true,
                  isBooked: true,
                },
              },
              traveler: {
                select: { identityStatus: true, suspendedAt: true },
              },
            },
          }),
        ]);

        if (
          !sender ||
          sender.suspendedAt ||
          sender.identityStatus !== UserIdentityStatus.VERIFIED
        ) {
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
        if (
          trip.traveler.suspendedAt ||
          trip.traveler.identityStatus !== UserIdentityStatus.VERIFIED
        ) {
          throw new ForbiddenException(
            'The traveler must have verified their identity.',
          );
        }
        if (trip.departureAt <= now) {
          throw new ConflictException('The trip departure date has passed.');
        }
        if (trip.luggageOptions.length !== requestLines.length) {
          throw new ConflictException(
            'One or more selected luggage offers are unavailable.',
          );
        }
        const optionsById = new Map(
          trip.luggageOptions.map((option) => [option.id, option]),
        );
        const selections: LuggageBundleSelection[] = requestLines.map(
          (line) => {
            const option = optionsById.get(line.luggageOptionId);
            if (!option) {
              throw new ConflictException(
                'One or more selected luggage offers are unavailable.',
              );
            }
            if (
              isMultiLine &&
              (line.luggageType !== option.luggageType ||
                line.pricingMode !== option.pricingMode)
            ) {
              throw new ConflictException({
                code: 'BOOKING_OFFER_CHANGED',
                message: 'The selected luggage offer has changed.',
              });
            }
            if (
              option.pricingMode === LuggagePricingMode.FULL &&
              isMultiLine &&
              line.grams !== undefined
            ) {
              throw new BadRequestException(
                'A full-bag line must not include a weight.',
              );
            }
            return {
              luggageType: option.luggageType,
              pricingMode: option.pricingMode,
              ...(option.pricingMode === LuggagePricingMode.PER_KILO
                ? { grams: line.grams }
                : {}),
            };
          },
        );
        const quote = calculateLuggageBundleAmounts(
          trip.luggageOptions,
          selections,
          bookingFeeRateBasisPoints(this.config),
        );
        if (!quote) {
          throw new ConflictException(
            'One or more selected luggage offers are unavailable.',
          );
        }
        if (
          isMultiLine &&
          quote.totalAmountCents !== input.expectedTotalAmountCents
        ) {
          throw new ConflictException({
            code: 'BOOKING_PRICE_CHANGED',
            message: 'The luggage price changed; confirm the new total.',
            currentTotalAmountCents: quote.totalAmountCents,
            currentLines: quote.lines,
          });
        }
        for (const [index, line] of requestLines.entries()) {
          const option = optionsById.get(line.luggageOptionId)!;
          if (
            option.luggageType === LuggageType.HOLD &&
            line.items.some(
              (item) => item.category === ParcelCategory.BATTERIES,
            )
          ) {
            throw new BadRequestException(
              'Batteries are prohibited in checked luggage.',
            );
          }
        }

        const conversation = await this.messages.getOrCreateForBooking(
          transaction,
          input.tripId,
          senderId,
          trip.travelerId,
        );

        const instantBooking = trip.instantBooking;
        if (instantBooking) {
          for (const line of quote.lines) {
            const option = optionsById.get(line.luggageOptionId)!;
            await this.claimOptionCapacity(
              transaction,
              option.id,
              option.pricingMode,
              line.grams ?? option.maxGrams ?? 1,
            );
          }
        }

        const booking = await transaction.booking.create({
          data: {
            tripId: input.tripId,
            luggageOptionId: quote.lines[0].luggageOptionId,
            senderId,
            conversationId: conversation.id,
            grams: isMultiLine
              ? quote.lines.reduce(
                  (total, line) => total + (line.grams ?? 0),
                  0,
                )
              : input.grams!,
            declaredValueCents,
            transportAmountCents: quote.transportAmountCents,
            serviceFeeCents: quote.serviceFeeCents,
            totalAmountCents: quote.totalAmountCents,
            status: instantBooking
              ? BookingStatus.ACCEPTED
              : BookingStatus.REQUESTED,
            expiresAt: instantBooking
              ? null
              : new Date(now.getTime() + REQUEST_EXPIRATION_MS),
            recipient: {
              create: {
                name: input.recipient.name,
                email: input.recipient.email,
                phone: input.recipient.phone,
              },
            },
          },
        });

        await this.pushNotifications.enqueue(transaction, {
          recipientId: instantBooking ? senderId : trip.travelerId,
          type: instantBooking ? 'BOOKING_ACCEPTED' : 'BOOKING_REQUESTED',
          bookingId: booking.id,
          tripId: input.tripId,
          conversationId: conversation.id,
        });

        for (const [index, line] of quote.lines.entries()) {
          const selection = requestLines[index];
          const luggageLine = await transaction.bookingLuggageLine.create({
            data: {
              bookingId: booking.id,
              luggageOptionId: line.luggageOptionId,
              luggageType: line.luggageType,
              pricingMode: line.pricingMode,
              grams: line.grams ?? (!isMultiLine ? selection.grams : null),
              transportAmountCents: line.transportAmountCents,
              serviceFeeCents: line.serviceFeeCents,
              totalAmountCents: line.totalAmountCents,
            },
          });
          await transaction.parcelItem.createMany({
            data: selection.items.map((item) => ({
              bookingId: booking.id,
              luggageLineId: luggageLine.id,
              description: item.description,
              category: item.category,
              declaredValueCents: item.declaredValueCents,
            })),
          });
        }

        if (input.message) {
          await this.messages.createBookingRequestMessage(
            transaction,
            conversation.id,
            senderId,
            trip.travelerId,
            input.message,
          );
        }

        return this.toParticipantView(
          await transaction.booking.findUniqueOrThrow({
            where: { id: booking.id },
            include: BOOKING_INCLUDE,
          }),
        );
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
    const summaries = await getPublicReviewSummaries(this.prisma, [
      booking.senderId,
      booking.trip.travelerId,
    ]);
    return this.toParticipantView(booking, summaries);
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
            luggageOption: {
              select: { id: true, pricingMode: true, totalGrams: true },
            },
            luggageLines: {
              select: {
                grams: true,
                luggageOption: {
                  select: {
                    id: true,
                    pricingMode: true,
                    totalGrams: true,
                    maxGrams: true,
                  },
                },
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

        await this.claimBookingCapacity(transaction, current);
        await this.pushNotifications.enqueue(transaction, {
          recipientId: current.senderId,
          type: 'BOOKING_ACCEPTED',
          bookingId: id,
          tripId: current.tripId,
          conversationId: current.conversationId,
        });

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
        await this.pushNotifications.enqueue(transaction, {
          recipientId: current.senderId,
          type: 'BOOKING_REFUSED',
          bookingId: id,
          tripId: current.tripId,
          conversationId: current.conversationId,
        });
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
            luggageOption: {
              select: { id: true, pricingMode: true, totalGrams: true },
            },
            luggageLines: {
              select: {
                grams: true,
                luggageOption: {
                  select: {
                    id: true,
                    pricingMode: true,
                    totalGrams: true,
                    maxGrams: true,
                  },
                },
              },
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
          await this.restoreBookingCapacity(transaction, current);
        }

        await this.pushNotifications.enqueue(transaction, {
          recipientId:
            userId === current.senderId
              ? current.trip.travelerId
              : current.senderId,
          type: 'BOOKING_CANCELLED',
          bookingId: id,
          tripId: current.tripId,
          conversationId: current.conversationId,
        });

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
            luggageOption: {
              select: { id: true, pricingMode: true, totalGrams: true },
            },
            luggageLines: {
              select: {
                grams: true,
                luggageOption: {
                  select: {
                    id: true,
                    pricingMode: true,
                    totalGrams: true,
                    maxGrams: true,
                  },
                },
              },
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

        await this.restoreBookingCapacity(transaction, current);
        await this.pushNotifications.enqueue(transaction, {
          recipientId: current.senderId,
          type: 'BOOKING_REFUSED',
          bookingId: id,
          tripId: current.tripId,
          conversationId: current.conversationId,
        });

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

    const summaries = await getPublicReviewSummaries(
      this.prisma,
      bookings.flatMap((booking) => [
        booking.senderId,
        booking.trip.travelerId,
      ]),
    );

    return {
      data: bookings.map((booking) =>
        this.toParticipantView(booking, summaries),
      ),
      pagination: {
        page: pagination.page,
        limit: pagination.limit,
        total,
        totalPages: Math.ceil(total / pagination.limit),
      },
    };
  }

  private toPublicSender(
    sender: BookingWithDetails['sender'],
    summary: PublicReviewSummary = EMPTY_REVIEW_SUMMARY,
  ) {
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
      rating: summary.rating,
      reviewCount: summary.reviewCount,
    };
  }

  private toPublicTraveler(
    traveler: BookingWithDetails['trip']['traveler'],
    summary: PublicReviewSummary = EMPTY_REVIEW_SUMMARY,
  ) {
    const active = traveler.deletedAt === null;
    const firstName =
      traveler.firstName?.trim() ||
      traveler.name?.trim().split(/\s+/)[0] ||
      null;
    return {
      id: traveler.id,
      firstName: active ? firstName : null,
      description: active ? traveler.description : null,
      identityVerified:
        active && traveler.identityStatus === UserIdentityStatus.VERIFIED,
      profilePhotoAvailable: active && traveler.photoContentType !== null,
      rating: summary.rating,
      reviewCount: summary.reviewCount,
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

  private toParticipantView(
    booking: BookingWithDetails,
    summaries: Map<string, PublicReviewSummary> = new Map(),
  ) {
    const { travelerId: _travelerId, traveler, ...trip } = booking.trip;
    const { deliveryCode, sender, ...participantBooking } = booking;
    return {
      ...participantBooking,
      trip: {
        ...trip,
        traveler: this.toPublicTraveler(
          traveler,
          summaries.get(traveler.id) ?? EMPTY_REVIEW_SUMMARY,
        ),
      },
      sender: this.toPublicSender(
        sender,
        summaries.get(sender.id) ?? EMPTY_REVIEW_SUMMARY,
      ),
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

  private isOptionAvailableForWeight(
    option: {
      pricingMode: LuggagePricingMode;
      maxGrams: number | null;
      remainingGrams: number | null;
      isBooked: boolean;
    },
    grams: number,
  ): boolean {
    return option.pricingMode === LuggagePricingMode.FULL
      ? !option.isBooked && (option.maxGrams ?? 0) >= grams
      : (option.remainingGrams ?? 0) >= grams;
  }

  private async claimOptionCapacity(
    transaction: Prisma.TransactionClient,
    optionId: string,
    pricingMode: LuggagePricingMode,
    grams: number,
  ): Promise<void> {
    const claimed =
      pricingMode === LuggagePricingMode.FULL
        ? await transaction.tripLuggageOption.updateMany({
            where: { id: optionId, isBooked: false },
            data: { isBooked: true },
          })
        : await transaction.tripLuggageOption.updateMany({
            where: { id: optionId, remainingGrams: { gte: grams } },
            data: { remainingGrams: { decrement: grams } },
          });
    if (claimed.count !== 1) {
      throw new ConflictException(
        'The selected luggage option is unavailable.',
      );
    }
  }

  private async claimBookingCapacity(
    transaction: Prisma.TransactionClient,
    booking: {
      tripId: string;
      grams: number;
      luggageOptionId: string | null;
      luggageOption: {
        id: string;
        pricingMode: LuggagePricingMode;
      } | null;
      trip: { remainingGrams: number };
      luggageLines?: Array<{
        grams: number | null;
        luggageOption: {
          id: string;
          pricingMode: LuggagePricingMode;
          maxGrams: number | null;
        } | null;
      }>;
    },
  ): Promise<void> {
    if (booking.luggageLines?.length) {
      for (const line of booking.luggageLines) {
        if (!line.luggageOption) {
          throw new ConflictException(
            'A selected luggage offer is no longer available.',
          );
        }
        await this.claimOptionCapacity(
          transaction,
          line.luggageOption.id,
          line.luggageOption.pricingMode,
          line.grams ?? line.luggageOption.maxGrams ?? 1,
        );
      }
      return;
    }
    if (booking.luggageOptionId && booking.luggageOption) {
      await this.claimOptionCapacity(
        transaction,
        booking.luggageOption.id,
        booking.luggageOption.pricingMode,
        booking.grams,
      );
      return;
    }
    const capacity = await transaction.trip.updateMany({
      where: {
        id: booking.tripId,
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
  }

  async restoreBookingCapacity(
    transaction: Prisma.TransactionClient,
    booking: {
      tripId: string;
      grams: number;
      luggageOptionId: string | null;
      luggageOption: {
        id: string;
        pricingMode: LuggagePricingMode;
        totalGrams: number | null;
      } | null;
      trip: { totalGrams: number };
      luggageLines?: Array<{
        grams: number | null;
        luggageOption: {
          id: string;
          pricingMode: LuggagePricingMode;
          totalGrams: number | null;
        } | null;
      }>;
    },
  ): Promise<void> {
    if (booking.luggageLines?.length) {
      for (const line of booking.luggageLines) {
        if (!line.luggageOption) {
          throw new ConflictException(
            'A selected luggage offer could not be restored.',
          );
        }
        const restored =
          line.luggageOption.pricingMode === LuggagePricingMode.FULL
            ? await transaction.tripLuggageOption.updateMany({
                where: { id: line.luggageOption.id, isBooked: true },
                data: { isBooked: false },
              })
            : await transaction.tripLuggageOption.updateMany({
                where: {
                  id: line.luggageOption.id,
                  remainingGrams: {
                    lte: line.luggageOption.totalGrams! - (line.grams ?? 0),
                  },
                },
                data: { remainingGrams: { increment: line.grams ?? 0 } },
              });
        if (restored.count !== 1) {
          throw new ConflictException(
            'The luggage option capacity could not be restored safely.',
          );
        }
      }
      return;
    }
    if (booking.luggageOptionId && booking.luggageOption) {
      const restored =
        booking.luggageOption.pricingMode === LuggagePricingMode.FULL
          ? await transaction.tripLuggageOption.updateMany({
              where: {
                id: booking.luggageOption.id,
                isBooked: true,
              },
              data: { isBooked: false },
            })
          : await transaction.tripLuggageOption.updateMany({
              where: {
                id: booking.luggageOption.id,
                remainingGrams: {
                  lte: booking.luggageOption.totalGrams! - booking.grams,
                },
              },
              data: { remainingGrams: { increment: booking.grams } },
            });
      if (restored.count !== 1) {
        throw new ConflictException(
          'The luggage option capacity could not be restored safely.',
        );
      }
      return;
    }
    const restored = await transaction.trip.updateMany({
      where: {
        id: booking.tripId,
        remainingGrams: {
          lte: booking.trip.totalGrams - booking.grams,
        },
      },
      data: { remainingGrams: { increment: booking.grams } },
    });
    if (restored.count !== 1) {
      throw new ConflictException(
        'The trip capacity could not be restored safely.',
      );
    }
  }
}
