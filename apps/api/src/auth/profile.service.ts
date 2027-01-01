import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  BookingStatus,
  Prisma,
  TripStatus,
  UserIdentityStatus,
} from '@prisma/client';
import { createHmac } from 'node:crypto';
import sharp, { type Metadata } from 'sharp';
import { PrismaService } from '../prisma/prisma.service.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';
import { UpdateCommunicationPreferencesDto } from './dto/update-communication-preferences.dto.js';
import { UpdateProfileDto } from './dto/update-profile.dto.js';

const PROFILE_PHOTO_MAX_BYTES = 5 * 1024 * 1024;
const PROFILE_PHOTO_MAX_DIMENSION = 4096;
const PROFILE_PHOTO_MAX_PIXELS = 16_000_000;
const BLOCKING_BOOKING_STATUSES: BookingStatus[] = [
  BookingStatus.ACCEPTED,
  BookingStatus.PAID,
  BookingStatus.PICKED_UP,
  BookingStatus.DISPUTED,
];
const CANCELABLE_TRIP_STATUSES: TripStatus[] = [
  TripStatus.DRAFT,
  TripStatus.PUBLISHED,
  TripStatus.PAUSED,
];

@Injectable()
export class ProfileService {
  private readonly hashSecret: string;

  constructor(
    private readonly prisma: PrismaService,
    config: ConfigService,
    private readonly pushNotifications: PushNotificationsService,
  ) {
    this.hashSecret = config.getOrThrow<string>('AUTH_HASH_SECRET');
  }

  async updateProfile(userId: string, input: UpdateProfileDto) {
    const data: Prisma.UserUpdateManyMutationInput = {};
    if (input.name !== undefined) data.name = input.name;
    if (input.phone !== undefined) {
      const phone = input.phone || null;
      const currentUser = await this.prisma.user.findFirst({
        where: { id: userId, deletedAt: null },
        select: { phone: true },
      });
      if (!currentUser) {
        throw new UnauthorizedException(
          'The authenticated account is unavailable.',
        );
      }
      data.phone = phone;
      if (currentUser.phone !== phone) data.phoneVerifiedAt = null;
    }
    if (input.postalAddress !== undefined) {
      data.postalAddress = input.postalAddress || null;
    }
    if (input.description !== undefined) {
      data.description = input.description || null;
    }
    if (Object.keys(data).length > 0) {
      const updated = await this.prisma.user.updateMany({
        where: { id: userId, deletedAt: null },
        data,
      });
      this.requireOneActiveAccountUpdate(updated.count);
    }
    return this.getProfile(userId);
  }

  async updateCommunicationPreferences(
    userId: string,
    input: UpdateCommunicationPreferencesDto,
  ) {
    const updated = await this.prisma.user.updateMany({
      where: { id: userId, deletedAt: null },
      data: {
        emailProductUpdates: input.emailProductUpdates,
        emailPromotions: input.emailPromotions,
      },
    });
    this.requireOneActiveAccountUpdate(updated.count);
    return this.getProfile(userId);
  }

  async requestIdentityVerification(userId: string) {
    const user = await this.prisma.user.findFirst({
      where: { id: userId, deletedAt: null },
      select: { identityStatus: true },
    });
    if (!user) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }
    if (user.identityStatus === UserIdentityStatus.VERIFIED) {
      throw new ConflictException('This identity is already verified.');
    }
    if (user.identityStatus !== UserIdentityStatus.PENDING) {
      const updated = await this.prisma.user.updateMany({
        where: {
          id: userId,
          deletedAt: null,
          identityStatus: {
            in: [UserIdentityStatus.UNVERIFIED, UserIdentityStatus.REJECTED],
          },
        },
        data: {
          identityStatus: UserIdentityStatus.PENDING,
          identityReviewReason: null,
        },
      });
      if (updated.count !== 1) {
        const latest = await this.prisma.user.findFirst({
          where: { id: userId, deletedAt: null },
          select: { identityStatus: true },
        });
        if (latest?.identityStatus !== UserIdentityStatus.PENDING) {
          throw new ConflictException(
            'The identity status changed. Refresh the profile and try again.',
          );
        }
      }
    }
    return this.getProfile(userId);
  }

  async updatePhoto(userId: string, input: Buffer) {
    if (input.byteLength > PROFILE_PHOTO_MAX_BYTES) {
      throw new BadRequestException('Profile photos cannot exceed 5 MB.');
    }
    const source = sharp(input, {
      failOn: 'error',
      limitInputPixels: PROFILE_PHOTO_MAX_PIXELS,
    });
    let metadata: Metadata;
    try {
      metadata = await source.metadata();
    } catch {
      throw new BadRequestException('The uploaded image is invalid.');
    }
    if (
      !['jpeg', 'png'].includes(metadata.format ?? '') ||
      !metadata.width ||
      !metadata.height ||
      metadata.width > PROFILE_PHOTO_MAX_DIMENSION ||
      metadata.height > PROFILE_PHOTO_MAX_DIMENSION ||
      metadata.width * metadata.height > PROFILE_PHOTO_MAX_PIXELS
    ) {
      throw new BadRequestException(
        'Use a JPEG or PNG image no larger than 4096 × 4096 pixels.',
      );
    }

    const normalized = await sharp(input, {
      failOn: 'error',
      limitInputPixels: PROFILE_PHOTO_MAX_PIXELS,
    })
      .rotate()
      .resize(512, 512, { fit: 'cover', position: 'centre' })
      .flatten({ background: '#ffffff' })
      .jpeg({ quality: 85 })
      .toBuffer();

    const updated = await this.prisma.user.updateMany({
      where: { id: userId, deletedAt: null },
      data: {
        profilePhoto: normalized,
        photoContentType: 'image/jpeg',
      },
    });
    this.requireOneActiveAccountUpdate(updated.count);
    return this.getProfile(userId);
  }

  async getPhoto(
    userId: string,
  ): Promise<{ bytes: Uint8Array; contentType: string }> {
    const photo = await this.prisma.user.findFirst({
      where: { id: userId, deletedAt: null },
      select: { profilePhoto: true, photoContentType: true },
    });
    if (!photo?.profilePhoto || !photo.photoContentType) {
      throw new NotFoundException('The profile photo is unavailable.');
    }
    return { bytes: photo.profilePhoto, contentType: photo.photoContentType };
  }

  async deletePhoto(userId: string) {
    const updated = await this.prisma.user.updateMany({
      where: { id: userId, deletedAt: null },
      data: { profilePhoto: null, photoContentType: null },
    });
    this.requireOneActiveAccountUpdate(updated.count);
    return this.getProfile(userId);
  }

  async closeAccount(userId: string) {
    return this.prisma.$transaction(
      async (transaction) => {
        await transaction.$queryRaw`
          SELECT id FROM users WHERE id = ${userId}::uuid FOR UPDATE
        `;
        await transaction.$queryRaw`
          SELECT id FROM trips WHERE traveler_id = ${userId}::uuid FOR UPDATE
        `;
        await transaction.$queryRaw`
          SELECT id
          FROM bookings
          WHERE sender_id = ${userId}::uuid
             OR trip_id IN (
               SELECT id FROM trips WHERE traveler_id = ${userId}::uuid
             )
          FOR UPDATE
        `;
        const user = await transaction.user.findFirst({
          where: { id: userId, deletedAt: null },
          select: { email: true },
        });
        if (!user?.email) {
          throw new UnauthorizedException(
            'The authenticated account is unavailable.',
          );
        }

        const relatedBookings = {
          OR: [{ senderId: userId }, { trip: { is: { travelerId: userId } } }],
        } satisfies Prisma.BookingWhereInput;
        const inProgressBooking = await transaction.booking.findFirst({
          where: {
            ...relatedBookings,
            status: { in: BLOCKING_BOOKING_STATUSES },
          },
          select: { id: true },
        });
        if (inProgressBooking) {
          throw new ConflictException(
            'The account cannot be closed while a reservation is in progress.',
          );
        }

        const emailKey = createHmac('sha256', this.hashSecret)
          .update(`email:${user.email.trim().toLowerCase()}`)
          .digest('hex');
        const cancelledBookings = await transaction.booking.findMany({
          where: { ...relatedBookings, status: BookingStatus.REQUESTED },
          select: {
            id: true,
            senderId: true,
            tripId: true,
            conversationId: true,
            trip: { select: { travelerId: true } },
          },
        });
        await transaction.booking.updateMany({
          where: { ...relatedBookings, status: BookingStatus.REQUESTED },
          data: { status: BookingStatus.CANCELLED },
        });
        for (const booking of cancelledBookings) {
          await this.pushNotifications.enqueue(transaction, {
            recipientId:
              booking.senderId === userId
                ? booking.trip.travelerId
                : booking.senderId,
            type: 'BOOKING_CANCELLED',
            bookingId: booking.id,
            tripId: booking.tripId,
            conversationId: booking.conversationId,
          });
        }
        await transaction.trip.updateMany({
          where: {
            travelerId: userId,
            status: { in: CANCELABLE_TRIP_STATUSES },
          },
          data: { status: TripStatus.CANCELLED },
        });
        await transaction.message.updateMany({
          where: {
            conversation: {
              is: { OR: [{ senderId: userId }, { travelerId: userId }] },
            },
          },
          data: { content: '[removed]' },
        });
        await transaction.parcelItem.updateMany({
          where: { booking: { is: relatedBookings } },
          data: { description: '[removed]' },
        });
        await transaction.bookingDispute.updateMany({
          where: { booking: { is: relatedBookings } },
          data: { reason: '[removed]' },
        });
        await transaction.messageReport.updateMany({
          where: {
            OR: [
              { reporterId: userId },
              {
                conversation: {
                  is: {
                    OR: [{ senderId: userId }, { travelerId: userId }],
                  },
                },
              },
            ],
          },
          data: { comment: null },
        });
        await transaction.recipient.deleteMany({
          where: { booking: { is: relatedBookings } },
        });
        await transaction.bookingDeliveryCode.deleteMany({
          where: { booking: { is: relatedBookings } },
        });
        await transaction.emailOtp.deleteMany({ where: { emailKey } });
        await transaction.emailVerificationChallenge.deleteMany({
          where: { emailKey },
        });
        await transaction.otpSendEvent.deleteMany({ where: { emailKey } });
        await transaction.authLoginAttempt.deleteMany({ where: { emailKey } });
        await transaction.refreshToken.deleteMany({ where: { userId } });
        await transaction.pushDevice.deleteMany({ where: { userId } });
        await transaction.pushNotificationOutbox.deleteMany({
          where: { recipientId: userId },
        });
        await transaction.user.update({
          where: { id: userId },
          data: {
            email: null,
            name: null,
            firstName: null,
            lastName: null,
            birthDate: null,
            salutation: null,
            passwordHash: null,
            emailVerifiedAt: null,
            phone: null,
            phoneVerifiedAt: null,
            postalAddress: null,
            description: null,
            profilePhoto: null,
            photoContentType: null,
            emailProductUpdates: false,
            emailPromotions: false,
            pushMessages: false,
            pushBookingUpdates: false,
            identityStatus: UserIdentityStatus.UNVERIFIED,
            deletedAt: new Date(),
          },
        });

        return { closed: true };
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.Serializable },
    );
  }

  private async getProfile(userId: string) {
    const user = await this.prisma.user.findFirst({
      where: { id: userId, deletedAt: null },
      select: {
        id: true,
        email: true,
        name: true,
        phone: true,
        postalAddress: true,
        description: true,
        identityStatus: true,
        identityReviewReason: true,
        emailVerifiedAt: true,
        phoneVerifiedAt: true,
        photoContentType: true,
        emailProductUpdates: true,
        emailPromotions: true,
        pushMessages: true,
        pushBookingUpdates: true,
      },
    });
    if (!user?.email) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }
    const totalTrips = await this.prisma.trip.count({
      where: {
        travelerId: userId,
        status: { in: [TripStatus.PUBLISHED, TripStatus.COMPLETED] },
      },
    });
    return {
      ...user,
      emailVerified: user.emailVerifiedAt !== null,
      phoneVerified: user.phoneVerifiedAt !== null,
      profilePhotoAvailable: user.photoContentType !== null,
      savingsAvailable: false,
      totalTrips,
    };
  }

  private requireOneActiveAccountUpdate(count: number): void {
    if (count !== 1) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }
  }
}
