import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpException,
  HttpStatus,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { BookingStatus, Prisma } from '@prisma/client';
import {
  createHmac,
  randomInt,
  randomUUID,
  timingSafeEqual,
} from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service.js';
import {
  DELIVERY_CODE_HOURLY_SEND_LIMIT,
  DELIVERY_CODE_MAX_ATTEMPTS,
  DELIVERY_CODE_MAX_SUCCESSFUL_SENDS,
  DELIVERY_CODE_PENDING_TIMEOUT_MS,
  DELIVERY_CODE_SEND_COOLDOWN_MS,
  DELIVERY_CODE_TTL_MS,
} from './delivery-code.constants.js';
import { DeliveryCodeEmailService } from './delivery-code-email.service.js';
import { BookingsService } from './bookings.service.js';
import { OpenBookingDisputeDto } from './dto/delivery-code.dto.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';

const TRANSACTION_OPTIONS = { maxWait: 10_000, timeout: 10_000 };

const DELIVERY_BOOKING_INCLUDE = {
  trip: { select: { travelerId: true } },
  recipient: { select: { email: true } },
  deliveryCode: true,
} satisfies Prisma.BookingInclude;

type DeliveryBooking = Prisma.BookingGetPayload<{
  include: typeof DELIVERY_BOOKING_INCLUDE;
}>;

type PendingDeliveryCodeEmail = {
  bookingId: string;
  sendId: string;
  recipientEmail: string;
  code: string;
  codeHash: string;
};

@Injectable()
export class BookingDeliveryService {
  private readonly hashSecret: string;

  constructor(
    private readonly prisma: PrismaService,
    private readonly email: DeliveryCodeEmailService,
    private readonly bookings: BookingsService,
    private readonly pushNotifications: PushNotificationsService,
    config: ConfigService,
  ) {
    this.hashSecret = config.getOrThrow<string>('AUTH_HASH_SECRET');
  }

  async confirmPickup(bookingId: string, travelerId: string) {
    const pending = await this.beginCodeEmail(bookingId, travelerId, true);
    await this.sendAndActivate(pending);
    return this.bookings.findById(bookingId, travelerId);
  }

  async resendCode(bookingId: string, travelerId: string) {
    const pending = await this.beginCodeEmail(bookingId, travelerId, false);
    await this.sendAndActivate(pending);
    return this.bookings.findById(bookingId, travelerId);
  }

  async confirmDelivery(
    bookingId: string,
    travelerId: string,
    code: string,
  ) {
    const result = await this.prisma.$transaction(
      async (transaction) => {
        const booking = await this.lockBooking(transaction, bookingId);
        this.assertTraveler(booking, travelerId);
        if (booking.status !== BookingStatus.PICKED_UP) {
          throw new ConflictException(
            'Only a picked-up booking can be confirmed as delivered.',
          );
        }

        const delivery = booking.deliveryCode;
        if (
          !delivery?.codeHash ||
          !delivery.expiresAt ||
          delivery.expiresAt <= new Date()
        ) {
          throw new ConflictException(
            'There is no active delivery code. Request a new code.',
          );
        }
        if (delivery.pendingSendId) {
          throw new ConflictException(
            'A delivery code e-mail is currently being sent.',
          );
        }
        if (delivery.failedAttempts >= DELIVERY_CODE_MAX_ATTEMPTS) {
          return 'locked' as const;
        }

        const suppliedHash = this.hashCode(bookingId, code);
        const expected = Buffer.from(delivery.codeHash, 'hex');
        const supplied = Buffer.from(suppliedHash, 'hex');
        const matches =
          expected.length === supplied.length &&
          timingSafeEqual(expected, supplied);

        if (!matches) {
          const updated = await transaction.bookingDeliveryCode.update({
            where: { bookingId },
            data: { failedAttempts: { increment: 1 } },
            select: { failedAttempts: true },
          });
          return updated.failedAttempts >= DELIVERY_CODE_MAX_ATTEMPTS
            ? ('locked' as const)
            : ('invalid' as const);
        }

        const delivered = await transaction.booking.updateMany({
          where: { id: bookingId, status: BookingStatus.PICKED_UP },
          data: { status: BookingStatus.DELIVERED, deliveredAt: new Date() },
        });
        if (delivered.count !== 1) {
          throw new ConflictException(
            'The booking can no longer be confirmed as delivered.',
          );
        }

        await transaction.bookingDeliveryCode.update({
          where: { bookingId },
          data: { codeHash: null, expiresAt: null },
        });
        for (const recipientId of [booking.senderId, booking.trip.travelerId]) {
          await this.pushNotifications.enqueue(transaction, {
            recipientId,
            type: 'BOOKING_REVIEW_REQUESTED',
            bookingId,
            tripId: booking.tripId,
            conversationId: booking.conversationId,
          });
        }
        return 'delivered' as const;
      },
      TRANSACTION_OPTIONS,
    );

    if (result === 'invalid') {
      throw new BadRequestException('The delivery code is invalid.');
    }
    if (result === 'locked') {
      throw new HttpException(
        'The delivery-code attempt limit has been reached. Open a dispute.',
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
    return this.bookings.findById(bookingId, travelerId);
  }

  async openDispute(
    bookingId: string,
    userId: string,
    input: OpenBookingDisputeDto,
  ) {
    const reason = input.reason.trim();
    if (!reason || reason.length > 1_000) {
      throw new BadRequestException(
        'A dispute reason of at most 1000 characters is required.',
      );
    }

    await this.prisma.$transaction(
      async (transaction) => {
        const booking = await this.lockBooking(transaction, bookingId);
        this.assertParticipant(booking, userId);
        if (booking.status !== BookingStatus.PICKED_UP) {
          throw new ConflictException(
            'A dispute can only be opened after pickup and before delivery.',
          );
        }

        await transaction.booking.updateMany({
          where: { id: bookingId, status: BookingStatus.PICKED_UP },
          data: { status: BookingStatus.DISPUTED },
        });
        await transaction.bookingDispute.create({
          data: { bookingId, openedById: userId, reason },
        });
        await transaction.bookingDeliveryCode.updateMany({
          where: { bookingId },
          data: { codeHash: null, expiresAt: null },
        });
        const recipientId =
          booking.senderId === userId
            ? booking.trip.travelerId
            : booking.senderId;
        await this.pushNotifications.enqueue(transaction, {
          recipientId,
          type: 'BOOKING_DISPUTED',
          bookingId,
          tripId: booking.tripId,
          conversationId: booking.conversationId,
        });
      },
      TRANSACTION_OPTIONS,
    );

    return this.bookings.findById(bookingId, userId);
  }

  private async beginCodeEmail(
    bookingId: string,
    travelerId: string,
    confirmPickup: boolean,
  ): Promise<PendingDeliveryCodeEmail> {
    return this.prisma.$transaction(
      async (transaction) => {
        const booking = await this.lockBooking(transaction, bookingId);
        this.assertTraveler(booking, travelerId);

        if (confirmPickup) {
          if (booking.status !== BookingStatus.ACCEPTED) {
            throw new ConflictException(
              'Only an accepted booking can be picked up.',
            );
          }
        } else if (booking.status !== BookingStatus.PICKED_UP) {
          throw new ConflictException(
            'A new delivery code can only be sent after pickup.',
          );
        }

        const recipientEmail = booking.recipient?.email;
        if (!recipientEmail) {
          throw new BadRequestException(
            'A recipient e-mail address is required for delivery.',
          );
        }

        let delivery = booking.deliveryCode;
        if (!delivery) {
          delivery = await transaction.bookingDeliveryCode.create({
            data: { bookingId },
          });
        }

        const now = new Date();
        if (
          delivery.pendingSendId &&
          delivery.pendingStartedAt &&
          now.getTime() - delivery.pendingStartedAt.getTime() >
            DELIVERY_CODE_PENDING_TIMEOUT_MS
        ) {
          await transaction.bookingDeliveryCode.updateMany({
            where: {
              bookingId,
              pendingSendId: delivery.pendingSendId,
            },
            data: {
              pendingSendId: null,
              pendingCodeHash: null,
              pendingStartedAt: null,
            },
          });
          delivery = await transaction.bookingDeliveryCode.findUniqueOrThrow({
            where: { bookingId },
          });
        }

        if (delivery.pendingSendId) {
          throw new ConflictException(
            'A delivery code e-mail is already being sent.',
          );
        }
        if (delivery.failedAttempts >= DELIVERY_CODE_MAX_ATTEMPTS) {
          throw new HttpException(
            'The delivery-code attempt limit has been reached. Open a dispute.',
            HttpStatus.TOO_MANY_REQUESTS,
          );
        }
        if (
          delivery.successfulSends >= DELIVERY_CODE_MAX_SUCCESSFUL_SENDS
        ) {
          throw new HttpException(
            'The delivery-code e-mail limit has been reached. Open a dispute.',
            HttpStatus.TOO_MANY_REQUESTS,
          );
        }

        const [lastMinuteSends, hourlySends] = await Promise.all([
          transaction.deliveryCodeEmailSend.count({
            where: {
              bookingId,
              sentAt: {
                gt: new Date(now.getTime() - DELIVERY_CODE_SEND_COOLDOWN_MS),
              },
            },
          }),
          transaction.deliveryCodeEmailSend.count({
            where: {
              bookingId,
              sentAt: { gt: new Date(now.getTime() - 60 * 60 * 1_000) },
            },
          }),
        ]);
        if (
          lastMinuteSends > 0 ||
          hourlySends >= DELIVERY_CODE_HOURLY_SEND_LIMIT
        ) {
          throw new HttpException(
            'Too many delivery-code e-mails. Please try again later.',
            HttpStatus.TOO_MANY_REQUESTS,
          );
        }

        if (confirmPickup) {
          const pickedUp = await transaction.booking.updateMany({
            where: { id: bookingId, status: BookingStatus.ACCEPTED },
            data: { status: BookingStatus.PICKED_UP, pickedUpAt: now },
          });
          if (pickedUp.count !== 1) {
            throw new ConflictException(
              'The booking can no longer be confirmed as picked up.',
            );
          }
          await this.pushNotifications.enqueue(transaction, {
            recipientId: booking.senderId,
            type: 'BOOKING_PICKED_UP',
            bookingId,
            tripId: booking.tripId,
            conversationId: booking.conversationId,
          });
        }

        const code = randomInt(100_000, 1_000_000).toString();
        const sendId = randomUUID();
        const codeHash = this.hashCode(bookingId, code);
        await transaction.bookingDeliveryCode.update({
          where: { bookingId },
          data: {
            pendingSendId: sendId,
            pendingCodeHash: codeHash,
            pendingStartedAt: now,
          },
        });

        return { bookingId, sendId, recipientEmail, code, codeHash };
      },
      TRANSACTION_OPTIONS,
    );
  }

  private async sendAndActivate(
    pending: PendingDeliveryCodeEmail,
  ): Promise<void> {
    try {
      await this.email.sendDeliveryCode(pending.recipientEmail, pending.code);
    } catch (error) {
      await this.prisma.bookingDeliveryCode.updateMany({
        where: {
          bookingId: pending.bookingId,
          pendingSendId: pending.sendId,
        },
        data: {
          pendingSendId: null,
          pendingCodeHash: null,
          pendingStartedAt: null,
        },
      });
      throw error;
    }

    await this.prisma.$transaction(
      async (transaction) => {
        const booking = await this.lockBooking(transaction, pending.bookingId);
        const delivery = await transaction.bookingDeliveryCode.findUnique({
          where: { bookingId: pending.bookingId },
        });
        if (!delivery) {
          throw new NotFoundException('Delivery-code state not found.');
        }

        const isCurrentSend = delivery.pendingSendId === pending.sendId;
        const now = new Date();
        await transaction.deliveryCodeEmailSend.create({
          data: { id: pending.sendId, bookingId: pending.bookingId, sentAt: now },
        });
        await transaction.bookingDeliveryCode.update({
          where: { bookingId: pending.bookingId },
          data: {
            successfulSends: { increment: 1 },
            ...(isCurrentSend
              ? {
                  codeHash:
                    booking.status === BookingStatus.PICKED_UP
                      ? pending.codeHash
                      : null,
                  expiresAt:
                    booking.status === BookingStatus.PICKED_UP
                      ? new Date(now.getTime() + DELIVERY_CODE_TTL_MS)
                      : null,
                  pendingSendId: null,
                  pendingCodeHash: null,
                  pendingStartedAt: null,
                }
              : {}),
          },
        });
      },
      TRANSACTION_OPTIONS,
    );
  }

  private async lockBooking(
    transaction: Prisma.TransactionClient,
    bookingId: string,
  ): Promise<DeliveryBooking> {
    const locked = await transaction.$queryRaw<Array<{ id: string }>>`
      SELECT id FROM bookings WHERE id = ${bookingId}::uuid FOR UPDATE
    `;
    if (locked.length !== 1) {
      throw new NotFoundException('Booking not found.');
    }

    return transaction.booking.findUniqueOrThrow({
      where: { id: bookingId },
      include: DELIVERY_BOOKING_INCLUDE,
    });
  }

  private assertParticipant(booking: DeliveryBooking, userId: string): void {
    if (
      booking.senderId !== userId &&
      booking.trip.travelerId !== userId
    ) {
      throw new ForbiddenException(
        'Only the booking participants can access this booking.',
      );
    }
  }

  private assertTraveler(booking: DeliveryBooking, userId: string): void {
    this.assertParticipant(booking, userId);
    if (booking.trip.travelerId !== userId) {
      throw new ForbiddenException(
        'Only the trip traveler can perform this delivery action.',
      );
    }
  }

  private hashCode(bookingId: string, code: string): string {
    return createHmac('sha256', this.hashSecret)
      .update(`safarbag-delivery:${bookingId}:${code}`)
      .digest('hex');
  }
}
