import { ConfigService } from '@nestjs/config';
import {
  PushDeviceLocale,
  PushDevicePlatform,
  type Prisma,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { PushNotificationsService } from './push-notifications.service.js';

describe('PushNotificationsService', () => {
  it('associates a refreshed device token with the authenticated account', async () => {
    const upsert = vi.fn().mockResolvedValue({});
    const prisma = {
      user: {
        findFirst: vi.fn().mockResolvedValue({ id: 'user-2' }),
      },
      pushDevice: { upsert },
    } as unknown as PrismaService;
    const service = new PushNotificationsService(
      prisma,
      new ConfigService({
        NODE_ENV: 'test',
        FIREBASE_SERVICE_ACCOUNT_JSON: '',
      }),
    );

    await service.registerDevice('user-2', {
      token: 'fcm-token',
      platform: 'ios',
      locale: 'ar',
    });

    expect(upsert.mock.calls[0][0]).toEqual({
      where: { token: 'fcm-token' },
      create: {
        userId: 'user-2',
        token: 'fcm-token',
        platform: PushDevicePlatform.IOS,
        locale: PushDeviceLocale.AR,
      },
      update: {
        userId: 'user-2',
        platform: PushDevicePlatform.IOS,
        locale: PushDeviceLocale.AR,
      },
    });
  });

  it('stores English for an English device', async () => {
    const upsert = vi.fn().mockResolvedValue({});
    const prisma = {
      user: {
        findFirst: vi.fn().mockResolvedValue({ id: 'user-2' }),
      },
      pushDevice: { upsert },
    } as unknown as PrismaService;
    const service = new PushNotificationsService(
      prisma,
      new ConfigService({
        NODE_ENV: 'test',
        FIREBASE_SERVICE_ACCOUNT_JSON: '',
      }),
    );

    await service.registerDevice('user-2', {
      token: 'fcm-token',
      platform: 'ios',
      locale: 'en',
    });

    expect(upsert.mock.calls[0][0]).toEqual({
      where: { token: 'fcm-token' },
      create: {
        userId: 'user-2',
        token: 'fcm-token',
        platform: PushDevicePlatform.IOS,
        locale: PushDeviceLocale.EN,
      },
      update: {
        userId: 'user-2',
        platform: PushDevicePlatform.IOS,
        locale: PushDeviceLocale.EN,
      },
    });
  });

  it('queues only event metadata inside the caller transaction', async () => {
    const create = vi.fn().mockResolvedValue({ id: 'outbox-id' });
    const transaction = {
      pushNotificationOutbox: { create },
    };
    const service = new PushNotificationsService(
      {} as PrismaService,
      new ConfigService({
        NODE_ENV: 'test',
        FIREBASE_SERVICE_ACCOUNT_JSON: '',
      }),
    );

    await service.enqueue(transaction as unknown as Prisma.TransactionClient, {
      recipientId: 'user-2',
      type: 'MESSAGE_RECEIVED',
      tripId: 'trip-id',
      conversationId: 'conversation-id',
    });

    expect(create).toHaveBeenCalledWith({
      data: {
        recipientId: 'user-2',
        type: 'MESSAGE_RECEIVED',
        tripId: 'trip-id',
        conversationId: 'conversation-id',
      },
      select: { id: true },
    });
  });
});
