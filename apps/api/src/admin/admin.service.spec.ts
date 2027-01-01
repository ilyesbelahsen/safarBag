import { ForbiddenException } from '@nestjs/common';
import { AuthService } from '../auth/auth.service.js';
import { BookingsService } from '../bookings/bookings.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';
import { ReviewReportResolution } from '@prisma/client';
import { AdminService } from './admin.service.js';

describe('AdminService case separation', () => {
  function service(
    transaction: Record<string, unknown> = {},
    auth: Partial<AuthService> = {},
  ) {
    const prisma = {
      $transaction: vi.fn(
        async (callback: (client: unknown) => Promise<unknown>) =>
          callback(transaction),
      ),
    } as unknown as PrismaService;
    return new AdminService(
      prisma,
      auth as AuthService,
      {} as BookingsService,
      {
        enqueue: vi.fn().mockResolvedValue({ id: 'notification-id' }),
      } as unknown as PushNotificationsService,
    );
  }

  it('prevents an administrator from reviewing their own identity', async () => {
    const admin = service();

    await expect(
      admin.reviewIdentity('same-user', 'admin@example.com', 'same-user', true),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('prevents an administrator from resolving a report involving them', async () => {
    const admin = service({
      messageReport: {
        findUnique: vi.fn().mockResolvedValue({
          id: 'report-id',
          reporterId: 'another-user',
          handledAt: null,
          conversation: { senderId: 'same-user', travelerId: 'other-user' },
        }),
      },
    });
    await expect(
      admin.resolveReport('same-user', 'admin@example.com', 'report-id', {
        resolution: 'TREATED',
        note: 'Examined.',
      }),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('prevents an administrator from resolving a review report involving them', async () => {
    const admin = service({
      reviewReport: {
        findUnique: vi.fn().mockResolvedValue({
          id: 'review-report-id',
          reviewId: 'review-id',
          reporterId: 'reporter-id',
          handledAt: null,
          review: {
            reviewerId: 'same-user',
            revieweeId: 'other-user',
            removedAt: null,
          },
        }),
      },
    });

    await expect(
      admin.resolveReviewReport(
        'same-user',
        'admin@example.com',
        'review-report-id',
        {
          resolution: ReviewReportResolution.REMOVED,
          note: 'Motif confirmé.',
        },
      ),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('removes a reported review and records its reason in the audit log', async () => {
    const reviewUpdate = vi.fn().mockResolvedValue({ count: 1 });
    const reportsUpdate = vi.fn().mockResolvedValue({ count: 2 });
    const auditCreate = vi.fn().mockResolvedValue({});
    const admin = service({
      reviewReport: {
        findUnique: vi.fn().mockResolvedValue({
          id: 'review-report-id',
          reviewId: 'review-id',
          reporterId: 'reporter-id',
          handledAt: null,
          review: {
            reviewerId: 'reviewer-id',
            revieweeId: 'reviewee-id',
            removedAt: null,
          },
        }),
        updateMany: reportsUpdate,
      },
      review: { updateMany: reviewUpdate },
      adminAuditLog: { create: auditCreate },
    });

    await admin.resolveReviewReport(
      'admin-id',
      'admin@example.com',
      'review-report-id',
      {
        resolution: ReviewReportResolution.REMOVED,
        note: 'Contenu contraire aux règles.',
      },
    );

    expect(reviewUpdate).toHaveBeenCalledWith({
      where: { id: 'review-id', removedAt: null },
      data: {
        removedAt: expect.any(Date),
        removedReason: 'Contenu contraire aux règles.',
      },
    });
    expect(reportsUpdate).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { reviewId: 'review-id', handledAt: null },
        data: expect.objectContaining({
          resolution: ReviewReportResolution.REMOVED,
          adminNote: 'Contenu contraire aux règles.',
        }),
      }),
    );
    expect(auditCreate).toHaveBeenCalledWith({
      data: expect.objectContaining({
        action: 'REVIEW_REPORT_REMOVED',
        targetType: 'REVIEW',
        targetId: 'review-id',
        reason: 'Contenu contraire aux règles.',
      }),
    });
  });

  it('prevents an administrator from closing a dispute involving them', async () => {
    const admin = service({
      bookingDispute: {
        findUnique: vi.fn().mockResolvedValue({
          bookingId: 'booking-id',
          openedById: 'another-user',
          closedAt: null,
          booking: {
            senderId: 'same-user',
            status: 'DISPUTED',
            trip: { travelerId: 'traveler' },
          },
        }),
      },
    });

    await expect(
      admin.closeDispute('same-user', 'admin@example.com', 'booking-id', {
        outcome: 'CANCELLED',
        note: 'Décision motivée.',
      }),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('prevents an administrator from suspending their own account', async () => {
    const admin = service();

    await expect(
      admin.suspend(
        'same-user',
        'admin@example.com',
        'same-user',
        'Motif obligatoire.',
      ),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('revokes active tokens and records the actor when suspending an account', async () => {
    const userUpdate = vi.fn().mockResolvedValue({ count: 1 });
    const refreshRevoke = vi.fn().mockResolvedValue({ count: 2 });
    const adminSessionRevoke = vi.fn().mockResolvedValue({ count: 1 });
    const auditCreate = vi.fn().mockResolvedValue({});
    const admin = service({
      user: {
        findFirst: vi.fn().mockResolvedValue({
          id: 'target-user',
          suspendedAt: null,
        }),
        updateMany: userUpdate,
      },
      refreshToken: { updateMany: refreshRevoke },
      adminSession: { updateMany: adminSessionRevoke },
      adminAuditLog: { create: auditCreate },
    });

    const result = await admin.suspend(
      'admin-id',
      'admin@example.com',
      'target-user',
      'Motif confirmé.',
    );

    expect(result.id).toBe('target-user');
    expect(refreshRevoke).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: 'target-user', revokedAt: null },
      }),
    );
    expect(adminSessionRevoke).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: 'target-user', revokedAt: null },
      }),
    );
    expect(auditCreate).toHaveBeenCalledWith({
      data: expect.objectContaining({
        adminId: 'admin-id',
        actorLabel: 'admin@example.com',
        action: 'USER_SUSPENDED',
        targetId: 'target-user',
      }),
    });
  });
});
