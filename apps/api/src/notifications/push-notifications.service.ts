import { Cron } from '@nestjs/schedule';
import { Injectable, Logger, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  PushDeviceLocale,
  PushDevicePlatform,
  PushNotificationType,
  Prisma,
} from '@prisma/client';
import {
  cert,
  getApps,
  initializeApp,
  type ServiceAccount,
} from 'firebase-admin/app';
import { getMessaging, type Messaging } from 'firebase-admin/messaging';
import { PrismaService } from '../prisma/prisma.service.js';
import type { RegisterPushDeviceDto } from './dto/register-push-device.dto.js';
import type { UpdatePushPreferencesDto } from './dto/update-push-preferences.dto.js';

const BATCH_SIZE = 20;
const CLAIM_DURATION_MS = 2 * 60 * 1_000;
const MAX_RETRY_DELAY_MS = 60 * 60 * 1_000;

type EnqueueNotification = {
  recipientId: string;
  type: PushNotificationType;
  bookingId?: string;
  tripId?: string;
  conversationId?: string;
};

type ClaimedNotification = Prisma.PushNotificationOutboxGetPayload<{
  include: {
    recipient: {
      select: {
        pushMessages: true;
        pushBookingUpdates: true;
        pushDevices: {
          select: { token: true; locale: true };
        };
      };
    };
  };
}>;

const NOTIFICATION_COPY: Record<
  PushNotificationType,
  Record<PushDeviceLocale, string>
> = {
  MESSAGE_RECEIVED: {
    FR: 'Vous avez reçu un message. Ouvrez SafarBag pour le lire.',
    AR: 'لديك رسالة جديدة. افتح SafarBag لقراءتها.',
    EN: 'You have a new message. Open SafarBag to read it.',
  },
  BOOKING_REQUESTED: {
    FR: 'Vous avez une nouvelle demande de réservation.',
    AR: 'لديك طلب حجز جديد.',
    EN: 'You have a new booking request.',
  },
  BOOKING_ACCEPTED: {
    FR: 'Votre demande de réservation a été acceptée.',
    AR: 'تم قبول طلب الحجز الخاص بك.',
    EN: 'Your booking request was accepted.',
  },
  BOOKING_REFUSED: {
    FR: 'Votre demande de réservation a été refusée.',
    AR: 'تم رفض طلب الحجز الخاص بك.',
    EN: 'Your booking request was declined.',
  },
  BOOKING_CANCELLED: {
    FR: 'Une réservation a été annulée.',
    AR: 'تم إلغاء حجز.',
    EN: 'A booking has been cancelled.',
  },
  BOOKING_PICKED_UP: {
    FR: 'Une prise en charge a été confirmée.',
    AR: 'تم تأكيد استلام الأمتعة.',
    EN: 'A pickup has been confirmed.',
  },
  BOOKING_DELIVERED: {
    FR: 'Une livraison a été confirmée.',
    AR: 'تم تأكيد تسليم الأمتعة.',
    EN: 'A delivery has been confirmed.',
  },
  BOOKING_REVIEW_REQUESTED: {
    FR: 'Votre livraison est terminée. Donnez votre avis sur la réservation.',
    AR: 'اكتمل التسليم. شارك رأيك في الحجز.',
    EN: 'Your delivery is complete. Leave a review for the booking.',
  },
  BOOKING_DISPUTED: {
    FR: 'Une réservation fait l’objet d’un litige.',
    AR: 'هناك نزاع بشأن حجز.',
    EN: 'A booking is under dispute.',
  },
  BOOKING_DISPUTE_RESOLVED: {
    FR: 'Une décision a été rendue pour un litige.',
    AR: 'صدر قرار بشأن نزاع.',
    EN: 'A decision has been made about a dispute.',
  },
};

@Injectable()
export class PushNotificationsService {
  private readonly logger = new Logger(PushNotificationsService.name);
  private readonly messaging: Messaging | null;
  private dispatching = false;

  constructor(
    private readonly prisma: PrismaService,
    config: ConfigService,
  ) {
    const serviceAccountJson = config.get<string>(
      'FIREBASE_SERVICE_ACCOUNT_JSON',
    );
    if (!serviceAccountJson) {
      this.messaging = null;
      if (config.get<string>('NODE_ENV') !== 'test') {
        this.logger.warn(
          'FCM is not configured; queued push notifications are waiting for Firebase credentials.',
        );
      }
      return;
    }

    const serviceAccount = parseServiceAccount(serviceAccountJson);
    const app =
      getApps().find((candidate) => candidate.name === 'safarbag-push') ??
      initializeApp(
        {
          credential: cert(serviceAccount),
          projectId: serviceAccount.projectId,
        },
        'safarbag-push',
      );
    this.messaging = getMessaging(app);
  }

  async registerDevice(userId: string, input: RegisterPushDeviceDto) {
    const activeUser = await this.prisma.user.findFirst({
      where: { id: userId, deletedAt: null },
      select: { id: true },
    });
    if (!activeUser) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }

    const locale =
      input.locale === 'ar'
        ? PushDeviceLocale.AR
        : input.locale === 'en'
          ? PushDeviceLocale.EN
          : PushDeviceLocale.FR;
    await this.prisma.pushDevice.upsert({
      where: { token: input.token },
      create: {
        userId,
        token: input.token,
        platform:
          input.platform === 'ios'
            ? PushDevicePlatform.IOS
            : PushDevicePlatform.ANDROID,
        locale,
      },
      update: {
        userId,
        platform:
          input.platform === 'ios'
            ? PushDevicePlatform.IOS
            : PushDevicePlatform.ANDROID,
        locale,
      },
    });

    return { registered: true };
  }

  async removeDevice(userId: string, token: string) {
    const result = await this.prisma.pushDevice.deleteMany({
      where: { userId, token },
    });
    return { removed: result.count > 0 };
  }

  async updatePreferences(userId: string, input: UpdatePushPreferencesDto) {
    const result = await this.prisma.user.updateMany({
      where: { id: userId, deletedAt: null },
      data: {
        pushMessages: input.pushMessages,
        pushBookingUpdates: input.pushBookingUpdates,
      },
    });
    if (result.count !== 1) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }
    return this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: {
        pushMessages: true,
        pushBookingUpdates: true,
      },
    });
  }

  enqueue(
    transaction: Prisma.TransactionClient,
    notification: EnqueueNotification,
  ) {
    return transaction.pushNotificationOutbox.create({
      data: notification,
      select: { id: true },
    });
  }

  @Cron('*/15 * * * * *')
  async dispatchQueued(): Promise<void> {
    if (!this.messaging || this.dispatching) return;
    this.dispatching = true;
    try {
      const notifications = await this.claimBatch();
      for (const notification of notifications) {
        await this.deliver(notification);
      }
    } finally {
      this.dispatching = false;
    }
  }

  private async claimBatch(): Promise<ClaimedNotification[]> {
    return this.prisma.$transaction(async (transaction) => {
      const rows = await transaction.$queryRaw<Array<{ id: string }>>`
        SELECT id
        FROM push_notification_outbox
        WHERE delivered_at IS NULL
          AND available_at <= NOW()
          AND (locked_until IS NULL OR locked_until <= NOW())
        ORDER BY created_at, id
        FOR UPDATE SKIP LOCKED
        LIMIT ${BATCH_SIZE}
      `;
      if (rows.length === 0) return [];

      const ids = rows.map((row) => row.id);
      await transaction.pushNotificationOutbox.updateMany({
        where: { id: { in: ids } },
        data: { lockedUntil: new Date(Date.now() + CLAIM_DURATION_MS) },
      });
      return transaction.pushNotificationOutbox.findMany({
        where: { id: { in: ids } },
        include: {
          recipient: {
            select: {
              pushMessages: true,
              pushBookingUpdates: true,
              pushDevices: {
                select: { token: true, locale: true },
              },
            },
          },
        },
      });
    });
  }

  private async deliver(notification: ClaimedNotification): Promise<void> {
    const messagesEnabled =
      notification.type === PushNotificationType.MESSAGE_RECEIVED;
    const isEnabled = messagesEnabled
      ? notification.recipient.pushMessages
      : notification.recipient.pushBookingUpdates;
    const devices = isEnabled ? notification.recipient.pushDevices : [];

    try {
      for (const device of devices) {
        try {
          await this.messaging!.send({
            fid: device.token,
            notification: {
              title: 'SafarBag',
              body: NOTIFICATION_COPY[notification.type][device.locale],
            },
            data: {
              notificationId: notification.id,
              type: notification.type,
              ...(notification.bookingId
                ? { bookingId: notification.bookingId }
                : {}),
              ...(notification.tripId ? { tripId: notification.tripId } : {}),
              ...(notification.conversationId
                ? { conversationId: notification.conversationId }
                : {}),
            },
            android: {
              priority: 'high',
              notification: {
                channelId: 'safarbag_updates',
                visibility: 'private',
              },
            },
            apns: {
              headers: { 'apns-priority': '10' },
              payload: { aps: { sound: 'default' } },
            },
          });
        } catch (error) {
          if (isUnregisteredToken(error)) {
            await this.prisma.pushDevice.deleteMany({
              where: { userId: notification.recipientId, token: device.token },
            });
            continue;
          }
          throw error;
        }
      }

      await this.prisma.pushNotificationOutbox.update({
        where: { id: notification.id },
        data: {
          deliveredAt: new Date(),
          lockedUntil: null,
          lastError: null,
        },
      });
    } catch (error) {
      const attempts = notification.attempts + 1;
      const delayMs = Math.min(
        MAX_RETRY_DELAY_MS,
        60_000 * 2 ** Math.min(notification.attempts, 6),
      );
      const errorCode = getMessagingErrorCode(error);
      await this.prisma.pushNotificationOutbox.update({
        where: { id: notification.id },
        data: {
          attempts,
          availableAt: new Date(Date.now() + delayMs),
          lockedUntil: null,
          lastError: errorCode,
        },
      });
      this.logger.error(
        `Push notification ${notification.id} will retry after FCM error ${errorCode}.`,
      );
    }
  }
}

function parseServiceAccount(value: string): ServiceAccount & {
  projectId: string;
} {
  let decoded: unknown;
  try {
    decoded = JSON.parse(value);
  } catch {
    throw new Error('FIREBASE_SERVICE_ACCOUNT_JSON must contain valid JSON.');
  }
  if (
    typeof decoded !== 'object' ||
    decoded === null ||
    !('project_id' in decoded) ||
    typeof decoded.project_id !== 'string' ||
    decoded.project_id.trim() === '' ||
    !('client_email' in decoded) ||
    typeof decoded.client_email !== 'string' ||
    decoded.client_email.trim() === '' ||
    !('private_key' in decoded) ||
    typeof decoded.private_key !== 'string' ||
    decoded.private_key.trim() === ''
  ) {
    throw new Error(
      'FIREBASE_SERVICE_ACCOUNT_JSON must be a Firebase service account.',
    );
  }
  return {
    projectId: decoded.project_id,
    clientEmail: decoded.client_email,
    privateKey: decoded.private_key,
  };
}

function isUnregisteredToken(error: unknown): boolean {
  return (
    typeof error === 'object' &&
    error !== null &&
    'code' in error &&
    (error.code === 'messaging/invalid-registration-token' ||
      error.code === 'messaging/registration-token-not-registered')
  );
}

function getMessagingErrorCode(error: unknown): string {
  if (
    typeof error === 'object' &&
    error !== null &&
    'code' in error &&
    typeof error.code === 'string'
  ) {
    return error.code.slice(0, 200);
  }
  return 'messaging/unknown';
}
