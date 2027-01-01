import { ConflictException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { UserIdentityStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';
import { ProfileService } from './profile.service.js';

describe('ProfileService identity request', () => {
  it('allows a rejected user to submit a fresh manual review request', async () => {
    const findFirst = vi
      .fn()
      .mockResolvedValueOnce({ identityStatus: UserIdentityStatus.REJECTED })
      .mockResolvedValueOnce({
        id: 'user-id',
        email: 'person@example.com',
        name: 'Person',
        phone: null,
        postalAddress: null,
        description: null,
        identityStatus: UserIdentityStatus.PENDING,
        identityReviewReason: null,
        emailVerifiedAt: new Date(),
        phoneVerifiedAt: null,
        photoContentType: null,
        emailProductUpdates: false,
        emailPromotions: false,
      });
    const updateMany = vi.fn().mockResolvedValue({ count: 1 });
    const prisma = {
      user: { findFirst, updateMany },
      trip: { count: vi.fn().mockResolvedValue(0) },
    } as unknown as PrismaService;
    const profile = new ProfileService(
      prisma,
      new ConfigService({ AUTH_HASH_SECRET: 'a'.repeat(32) }),
      {
        enqueue: vi.fn().mockResolvedValue({ id: 'notification-id' }),
      } as unknown as PushNotificationsService,
    );

    const result = await profile.requestIdentityVerification('user-id');

    expect(updateMany).toHaveBeenCalledWith({
      where: {
        id: 'user-id',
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
    expect(result.identityStatus).toBe(UserIdentityStatus.PENDING);
    expect(result.identityReviewReason).toBeNull();
  });

  it('does not create another request for an already verified identity', async () => {
    const updateMany = vi.fn();
    const prisma = {
      user: {
        findFirst: vi.fn().mockResolvedValue({
          identityStatus: UserIdentityStatus.VERIFIED,
        }),
        updateMany,
      },
    } as unknown as PrismaService;
    const profile = new ProfileService(
      prisma,
      new ConfigService({ AUTH_HASH_SECRET: 'a'.repeat(32) }),
      {
        enqueue: vi.fn().mockResolvedValue({ id: 'notification-id' }),
      } as unknown as PushNotificationsService,
    );

    await expect(
      profile.requestIdentityVerification('user-id'),
    ).rejects.toBeInstanceOf(ConflictException);
    expect(updateMany).not.toHaveBeenCalled();
  });
});
