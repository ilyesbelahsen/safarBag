import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import {
  BookingDisputeOutcome,
  BookingStatus,
  MessageReportResolution,
  ReviewReportResolution,
  type Prisma,
  UserIdentityStatus,
  UserRole,
} from '@prisma/client';
import { createHash, randomBytes } from 'node:crypto';
import { AuthService } from '../auth/auth.service.js';
import { BookingsService } from '../bookings/bookings.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';
import { AdminDisputeActionDto } from './dto/admin-dispute-action.dto.js';
import { AdminReportActionDto } from './dto/admin-report-action.dto.js';
import { AdminReviewReportActionDto } from '../reviews/dto/admin-review-report-action.dto.js';

const ADMIN_SESSION_TTL_MS = 30 * 60 * 1_000;
const IN_PROGRESS_BOOKING_STATUSES: BookingStatus[] = [
  BookingStatus.REQUESTED,
  BookingStatus.ACCEPTED,
  BookingStatus.PAID,
  BookingStatus.PICKED_UP,
  BookingStatus.DISPUTED,
];
const IDENTITY_STATUSES = new Set(Object.values(UserIdentityStatus));
const REPORT_RESOLUTIONS = new Set([
  'OPEN',
  ...Object.values(MessageReportResolution),
  'ALL',
]);

@Injectable()
export class AdminService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly auth: AuthService,
    private readonly bookings: BookingsService,
    private readonly pushNotifications: PushNotificationsService,
  ) {}

  async login(email: string, password: string, clientIp: string) {
    const admin = await this.auth.verifyAdminPasswordCredentials(
      email,
      password,
      clientIp,
    );
    const activeAdmin = await this.prisma.user.findFirst({
      where: {
        id: admin.id,
        role: UserRole.ADMIN,
        deletedAt: null,
        suspendedAt: null,
      },
      select: { id: true },
    });
    if (!activeAdmin) {
      throw new UnauthorizedException('Administrator access is unavailable.');
    }

    const token = randomBytes(32).toString('base64url');
    const now = new Date();
    const expiresAt = new Date(now.getTime() + ADMIN_SESSION_TTL_MS);
    const tokenHash = this.hashToken(token);
    const session = await this.prisma.$transaction(async (transaction) => {
      await transaction.adminSession.deleteMany({
        where: {
          OR: [
            { expiresAt: { lt: now } },
            {
              revokedAt: {
                lt: new Date(now.getTime() - 30 * 24 * 60 * 60 * 1_000),
              },
            },
          ],
        },
      });
      const currentAdmin = await transaction.user.findFirst({
        where: {
          id: admin.id,
          role: UserRole.ADMIN,
          deletedAt: null,
          suspendedAt: null,
        },
        select: { id: true },
      });
      if (!currentAdmin) {
        throw new UnauthorizedException('Administrator access is unavailable.');
      }
      const created = await transaction.adminSession.create({
        data: { userId: admin.id, tokenHash, expiresAt },
        select: { id: true },
      });
      await this.audit(
        transaction,
        admin.id,
        admin.email,
        'ADMIN_LOGIN',
        'ADMIN_SESSION',
        created.id,
      );
      return created;
    });

    return {
      token,
      expiresIn: ADMIN_SESSION_TTL_MS / 1_000,
      user: { id: admin.id, email: admin.email },
      sessionId: session.id,
    };
  }

  async logout(adminId: string, email: string, sessionId: string) {
    await this.prisma.$transaction(async (transaction) => {
      const revoked = await transaction.adminSession.updateMany({
        where: { id: sessionId, userId: adminId, revokedAt: null },
        data: { revokedAt: new Date() },
      });
      if (revoked.count !== 1) {
        throw new UnauthorizedException('The administrator session expired.');
      }
      await this.audit(
        transaction,
        adminId,
        email,
        'ADMIN_LOGOUT',
        'ADMIN_SESSION',
        sessionId,
      );
    });
    return { loggedOut: true };
  }

  async listIdentity(statusInput?: string) {
    const status = statusInput ?? UserIdentityStatus.PENDING;
    if (!IDENTITY_STATUSES.has(status as UserIdentityStatus)) {
      throw new BadRequestException('Unknown identity status.');
    }
    return this.prisma.user.findMany({
      where: {
        identityStatus: status as UserIdentityStatus,
        deletedAt: null,
      },
      select: {
        id: true,
        email: true,
        firstName: true,
        lastName: true,
        name: true,
        identityStatus: true,
        identityReviewReason: true,
        createdAt: true,
      },
      orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
      take: 100,
    });
  }

  async getIdentity(userId: string) {
    const user = await this.prisma.user.findFirst({
      where: { id: userId, deletedAt: null },
      select: {
        id: true,
        email: true,
        firstName: true,
        lastName: true,
        name: true,
        identityStatus: true,
        identityReviewReason: true,
        createdAt: true,
      },
    });
    if (!user) throw new NotFoundException('Identity request not found.');
    return user;
  }

  async reviewIdentity(
    adminId: string,
    adminEmail: string,
    userId: string,
    verified: boolean,
    reason?: string,
  ) {
    this.assertNotSelf(adminId, userId);
    const status = verified
      ? UserIdentityStatus.VERIFIED
      : UserIdentityStatus.REJECTED;
    const note = verified
      ? null
      : this.requireNote(reason, 'A rejection reason');
    return this.prisma.$transaction(async (transaction) => {
      const updated = await transaction.user.updateMany({
        where: {
          id: userId,
          deletedAt: null,
          identityStatus: UserIdentityStatus.PENDING,
        },
        data: { identityStatus: status, identityReviewReason: note },
      });
      if (updated.count !== 1) {
        const exists = await transaction.user.findFirst({
          where: { id: userId, deletedAt: null },
          select: { id: true },
        });
        if (!exists) throw new NotFoundException('Identity request not found.');
        throw new ConflictException(
          'This identity request is no longer pending.',
        );
      }
      await this.audit(
        transaction,
        adminId,
        adminEmail,
        verified ? 'IDENTITY_VERIFIED' : 'IDENTITY_REJECTED',
        'USER',
        userId,
      );
      return transaction.user.findUniqueOrThrow({
        where: { id: userId },
        select: {
          id: true,
          identityStatus: true,
          identityReviewReason: true,
        },
      });
    });
  }

  async listReports(statusInput?: string) {
    const status = statusInput ?? 'OPEN';
    if (!REPORT_RESOLUTIONS.has(status)) {
      throw new BadRequestException('Unknown report status.');
    }
    const where =
      status === 'OPEN'
        ? { handledAt: null }
        : status === 'ALL'
          ? {}
          : { resolution: status as MessageReportResolution };
    return this.prisma.messageReport.findMany({
      where,
      select: {
        id: true,
        conversationId: true,
        messageId: true,
        reporterId: true,
        reason: true,
        comment: true,
        createdAt: true,
        handledAt: true,
        resolution: true,
      },
      orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
      take: 100,
    });
  }

  async getReport(reportId: string) {
    const report = await this.prisma.messageReport.findUnique({
      where: { id: reportId },
      select: {
        id: true,
        conversationId: true,
        messageId: true,
        reporterId: true,
        reason: true,
        comment: true,
        createdAt: true,
        handledAt: true,
        resolution: true,
        adminNote: true,
      },
    });
    if (!report) throw new NotFoundException('Report not found.');

    let context: Array<{
      id: string;
      authorId: string;
      content: string;
      createdAt: Date;
    }>;
    if (report.messageId) {
      const target = await this.prisma.message.findFirst({
        where: {
          id: report.messageId,
          conversationId: report.conversationId,
        },
        select: { id: true, authorId: true, content: true, createdAt: true },
      });
      if (!target) throw new NotFoundException('Reported message not found.');
      const [before, after] = await Promise.all([
        this.prisma.message.findMany({
          where: {
            conversationId: report.conversationId,
            OR: [
              { createdAt: { lt: target.createdAt } },
              { createdAt: target.createdAt, id: { lt: target.id } },
            ],
          },
          select: { id: true, authorId: true, content: true, createdAt: true },
          orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
          take: 3,
        }),
        this.prisma.message.findMany({
          where: {
            conversationId: report.conversationId,
            OR: [
              { createdAt: { gt: target.createdAt } },
              { createdAt: target.createdAt, id: { gt: target.id } },
            ],
          },
          select: { id: true, authorId: true, content: true, createdAt: true },
          orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
          take: 3,
        }),
      ]);
      context = [...before.reverse(), target, ...after];
    } else {
      context = (
        await this.prisma.message.findMany({
          where: { conversationId: report.conversationId },
          select: { id: true, authorId: true, content: true, createdAt: true },
          orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
          take: 10,
        })
      ).reverse();
    }
    return { ...report, context };
  }

  async resolveReport(
    adminId: string,
    adminEmail: string,
    reportId: string,
    input: AdminReportActionDto,
  ) {
    const note = this.requireNote(input.note, 'An internal note');
    return this.prisma.$transaction(async (transaction) => {
      const report = await transaction.messageReport.findUnique({
        where: { id: reportId },
        select: {
          id: true,
          reporterId: true,
          handledAt: true,
          conversation: {
            select: { senderId: true, travelerId: true },
          },
        },
      });
      if (!report) throw new NotFoundException('Report not found.');
      if (
        report.reporterId === adminId ||
        report.conversation.senderId === adminId ||
        report.conversation.travelerId === adminId
      ) {
        throw new ForbiddenException(
          'You cannot process a case concerning you.',
        );
      }
      if (report.handledAt) {
        throw new ConflictException('This report has already been processed.');
      }
      const now = new Date();
      const updated = await transaction.messageReport.updateMany({
        where: { id: reportId, handledAt: null },
        data: {
          handledAt: now,
          handledById: adminId,
          resolution: input.resolution,
          adminNote: note,
        },
      });
      if (updated.count !== 1) {
        throw new ConflictException('This report has already been processed.');
      }
      await this.audit(
        transaction,
        adminId,
        adminEmail,
        `REPORT_${input.resolution}`,
        'MESSAGE_REPORT',
        reportId,
      );
      return { id: reportId, handledAt: now, resolution: input.resolution };
    });
  }

  async listDisputes() {
    return this.prisma.bookingDispute.findMany({
      where: { closedAt: null },
      select: {
        bookingId: true,
        openedById: true,
        reason: true,
        createdAt: true,
        booking: {
          select: {
            status: true,
            trip: {
              select: {
                originCity: true,
                destinationCity: true,
                departureAt: true,
                traveler: { select: { id: true, email: true } },
              },
            },
            sender: { select: { id: true, email: true } },
          },
        },
      },
      orderBy: [{ createdAt: 'asc' }, { bookingId: 'asc' }],
      take: 100,
    });
  }

  async listReviewReports() {
    return this.prisma.reviewReport.findMany({
      where: { handledAt: null, review: { removedAt: null } },
      select: {
        id: true,
        reviewId: true,
        reporterId: true,
        reason: true,
        createdAt: true,
        handledAt: true,
        review: {
          select: {
            rating: true,
            comment: true,
            reviewer: { select: { id: true, email: true } },
            reviewee: { select: { id: true, email: true } },
            booking: {
              select: {
                trip: {
                  select: { originCity: true, destinationCity: true },
                },
              },
            },
          },
        },
      },
      orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
      take: 100,
    });
  }

  async getReviewReport(reportId: string) {
    const report = await this.prisma.reviewReport.findUnique({
      where: { id: reportId },
      select: {
        id: true,
        reviewId: true,
        reporterId: true,
        reason: true,
        createdAt: true,
        handledAt: true,
        handledById: true,
        resolution: true,
        adminNote: true,
        review: {
          select: {
            id: true,
            rating: true,
            comment: true,
            removedAt: true,
            removedReason: true,
            reviewer: { select: { id: true, email: true } },
            reviewee: { select: { id: true, email: true } },
            booking: {
              select: {
                id: true,
                trip: {
                  select: { originCity: true, destinationCity: true },
                },
              },
            },
          },
        },
      },
    });
    if (!report) throw new NotFoundException('Review report not found.');
    return report;
  }

  async resolveReviewReport(
    adminId: string,
    adminEmail: string,
    reportId: string,
    input: AdminReviewReportActionDto,
  ) {
    const note = this.requireNote(input.note, 'A review report decision');
    return this.prisma.$transaction(async (transaction) => {
      const report = await transaction.reviewReport.findUnique({
        where: { id: reportId },
        select: {
          id: true,
          reviewId: true,
          reporterId: true,
          handledAt: true,
          review: {
            select: {
              reviewerId: true,
              revieweeId: true,
              removedAt: true,
            },
          },
        },
      });
      if (!report) throw new NotFoundException('Review report not found.');
      if (
        report.reporterId === adminId ||
        report.review.reviewerId === adminId ||
        report.review.revieweeId === adminId
      ) {
        throw new ForbiddenException(
          'You cannot process a case concerning you.',
        );
      }
      if (report.handledAt) {
        throw new ConflictException('This review report is already resolved.');
      }

      const now = new Date();
      if (input.resolution === ReviewReportResolution.REMOVED) {
        if (report.review.removedAt) {
          throw new ConflictException('This review has already been removed.');
        }
        const removed = await transaction.review.updateMany({
          where: { id: report.reviewId, removedAt: null },
          data: { removedAt: now, removedReason: note },
        });
        if (removed.count !== 1) {
          throw new ConflictException('This review has already been removed.');
        }
        await transaction.reviewReport.updateMany({
          where: { reviewId: report.reviewId, handledAt: null },
          data: {
            handledAt: now,
            handledById: adminId,
            resolution: ReviewReportResolution.REMOVED,
            adminNote: note,
          },
        });
      } else {
        const resolved = await transaction.reviewReport.updateMany({
          where: { id: reportId, handledAt: null },
          data: {
            handledAt: now,
            handledById: adminId,
            resolution: ReviewReportResolution.REJECTED,
            adminNote: note,
          },
        });
        if (resolved.count !== 1) {
          throw new ConflictException(
            'This review report is already resolved.',
          );
        }
      }
      await this.audit(
        transaction,
        adminId,
        adminEmail,
        `REVIEW_REPORT_${input.resolution}`,
        'REVIEW',
        report.reviewId,
        note,
      );
      return {
        id: reportId,
        reviewId: report.reviewId,
        handledAt: now,
        resolution: input.resolution,
      };
    });
  }

  async getDispute(bookingId: string) {
    const dispute = await this.prisma.bookingDispute.findUnique({
      where: { bookingId },
      select: {
        bookingId: true,
        openedById: true,
        reason: true,
        createdAt: true,
        closedAt: true,
        outcome: true,
        internalNote: true,
        booking: {
          select: {
            id: true,
            status: true,
            grams: true,
            totalAmountCents: true,
            pickedUpAt: true,
            trip: {
              select: {
                originCity: true,
                destinationCity: true,
                departureAt: true,
                traveler: { select: { id: true, email: true } },
              },
            },
            sender: { select: { id: true, email: true } },
            parcelItems: {
              select: {
                description: true,
                category: true,
                declaredValueCents: true,
              },
            },
            luggageLines: {
              select: {
                luggageType: true,
                pricingMode: true,
                grams: true,
                totalAmountCents: true,
              },
            },
          },
        },
      },
    });
    if (!dispute) throw new NotFoundException('Dispute not found.');
    return dispute;
  }

  async closeDispute(
    adminId: string,
    adminEmail: string,
    bookingId: string,
    input: AdminDisputeActionDto,
  ) {
    const note = this.requireNote(input.note, 'A final decision note');
    return this.prisma.$transaction(async (transaction) => {
      const dispute = await transaction.bookingDispute.findUnique({
        where: { bookingId },
        select: {
          bookingId: true,
          openedById: true,
          closedAt: true,
          booking: {
            select: {
              id: true,
              status: true,
              tripId: true,
              grams: true,
              luggageOptionId: true,
              pickedUpAt: true,
              luggageOption: {
                select: { id: true, pricingMode: true, totalGrams: true },
              },
              trip: {
                select: {
                  totalGrams: true,
                  departureAt: true,
                  travelerId: true,
                },
              },
              senderId: true,
              conversationId: true,
              luggageLines: {
                select: {
                  grams: true,
                  luggageOption: {
                    select: { id: true, pricingMode: true, totalGrams: true },
                  },
                },
              },
            },
          },
        },
      });
      if (!dispute) throw new NotFoundException('Dispute not found.');
      if (
        dispute.openedById === adminId ||
        dispute.booking.senderId === adminId ||
        dispute.booking.trip.travelerId === adminId
      ) {
        throw new ForbiddenException(
          'You cannot process a case concerning you.',
        );
      }
      if (
        dispute.closedAt ||
        dispute.booking.status !== BookingStatus.DISPUTED
      ) {
        throw new ConflictException('This dispute has already been closed.');
      }

      const now = new Date();
      const bookingStatus =
        input.outcome === BookingDisputeOutcome.DELIVERED
          ? BookingStatus.DELIVERED
          : BookingStatus.CANCELLED;
      const updatedBooking = await transaction.booking.updateMany({
        where: { id: bookingId, status: BookingStatus.DISPUTED },
        data: {
          status: bookingStatus,
          ...(bookingStatus === BookingStatus.DELIVERED
            ? { deliveredAt: now }
            : {}),
        },
      });
      if (updatedBooking.count !== 1) {
        throw new ConflictException('This dispute has already been closed.');
      }

      if (
        input.outcome === BookingDisputeOutcome.CANCELLED &&
        dispute.booking.pickedUpAt === null &&
        dispute.booking.trip.departureAt > now
      ) {
        await this.bookings.restoreBookingCapacity(transaction, {
          ...dispute.booking,
          trip: { totalGrams: dispute.booking.trip.totalGrams },
        });
      }
      await transaction.bookingDispute.update({
        where: { bookingId },
        data: {
          closedAt: now,
          outcome: input.outcome,
          internalNote: note,
          closedById: adminId,
        },
      });
      for (const recipientId of [
        dispute.booking.senderId,
        dispute.booking.trip.travelerId,
      ]) {
        await this.pushNotifications.enqueue(transaction, {
          recipientId,
          type: 'BOOKING_DISPUTE_RESOLVED',
          bookingId,
          tripId: dispute.booking.tripId,
          conversationId: dispute.booking.conversationId,
        });
        if (bookingStatus === BookingStatus.DELIVERED) {
          await this.pushNotifications.enqueue(transaction, {
            recipientId,
            type: 'BOOKING_REVIEW_REQUESTED',
            bookingId,
            tripId: dispute.booking.tripId,
            conversationId: dispute.booking.conversationId,
          });
        }
      }
      await transaction.bookingDeliveryCode.updateMany({
        where: { bookingId },
        data: { codeHash: null, expiresAt: null },
      });
      const publicDecision =
        input.outcome === BookingDisputeOutcome.DELIVERED
          ? 'Décision de SafarBag : le colis est considéré comme livré après examen du litige.'
          : 'Décision de SafarBag : la réservation est annulée après examen du litige.';
      await transaction.message.create({
        data: {
          conversationId: dispute.booking.conversationId,
          authorId: adminId,
          content: publicDecision,
        },
      });
      await this.audit(
        transaction,
        adminId,
        adminEmail,
        `DISPUTE_${input.outcome}`,
        'BOOKING_DISPUTE',
        bookingId,
      );
      return { bookingId, status: bookingStatus, outcome: input.outcome };
    });
  }

  async listSuspensions(stateInput?: string, emailInput?: string) {
    const state = stateInput ?? 'SUSPENDED';
    if (!['ACTIVE', 'SUSPENDED'].includes(state)) {
      throw new BadRequestException('Unknown account state.');
    }
    const email = emailInput?.trim();
    return this.prisma.user.findMany({
      where: {
        deletedAt: null,
        suspendedAt: state === 'SUSPENDED' ? { not: null } : null,
        ...(email
          ? { email: { contains: email, mode: 'insensitive' as const } }
          : {}),
      },
      select: {
        id: true,
        email: true,
        name: true,
        role: true,
        suspendedAt: true,
        suspensionReason: true,
        createdAt: true,
      },
      orderBy: [{ suspendedAt: 'desc' }, { createdAt: 'desc' }],
      take: 100,
    });
  }

  async getSuspension(userId: string) {
    const user = await this.prisma.user.findFirst({
      where: { id: userId, deletedAt: null },
      select: {
        id: true,
        email: true,
        name: true,
        role: true,
        suspendedAt: true,
        suspensionReason: true,
        createdAt: true,
      },
    });
    if (!user) throw new NotFoundException('Account not found.');
    const bookings = await this.prisma.booking.findMany({
      where: {
        status: { in: IN_PROGRESS_BOOKING_STATUSES },
        OR: [{ senderId: userId }, { trip: { is: { travelerId: userId } } }],
      },
      select: {
        id: true,
        status: true,
        createdAt: true,
        sender: { select: { id: true, email: true } },
        trip: {
          select: {
            originCity: true,
            destinationCity: true,
            departureAt: true,
            traveler: { select: { id: true, email: true } },
          },
        },
      },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: 100,
    });
    return { ...user, inProgressBookings: bookings };
  }

  async suspend(
    adminId: string,
    adminEmail: string,
    userId: string,
    reasonInput: string,
  ) {
    this.assertNotSelf(adminId, userId);
    const reason = this.requireNote(reasonInput, 'A suspension reason');
    return this.prisma.$transaction(async (transaction) => {
      const target = await transaction.user.findFirst({
        where: { id: userId, deletedAt: null },
        select: { id: true, suspendedAt: true },
      });
      if (!target) throw new NotFoundException('Account not found.');
      if (target.suspendedAt) {
        throw new ConflictException('This account is already suspended.');
      }
      const now = new Date();
      const updated = await transaction.user.updateMany({
        where: { id: userId, deletedAt: null, suspendedAt: null },
        data: {
          suspendedAt: now,
          suspensionReason: reason,
          suspendedById: adminId,
        },
      });
      if (updated.count !== 1) {
        throw new ConflictException('The account state changed.');
      }
      await transaction.refreshToken.updateMany({
        where: { userId, revokedAt: null },
        data: { revokedAt: now },
      });
      await transaction.adminSession.updateMany({
        where: { userId, revokedAt: null },
        data: { revokedAt: now },
      });
      await this.audit(
        transaction,
        adminId,
        adminEmail,
        'USER_SUSPENDED',
        'USER',
        userId,
      );
      return { id: userId, suspendedAt: now };
    });
  }

  async reinstate(adminId: string, adminEmail: string, userId: string) {
    this.assertNotSelf(adminId, userId);
    return this.prisma.$transaction(async (transaction) => {
      const user = await transaction.user.findFirst({
        where: { id: userId, deletedAt: null },
        select: { id: true, suspendedAt: true },
      });
      if (!user) throw new NotFoundException('Account not found.');
      if (!user.suspendedAt) {
        throw new ConflictException('This account is not suspended.');
      }
      const updated = await transaction.user.updateMany({
        where: { id: userId, deletedAt: null, suspendedAt: { not: null } },
        data: {
          suspendedAt: null,
          suspensionReason: null,
          suspendedById: null,
        },
      });
      if (updated.count !== 1) {
        throw new ConflictException('The account state changed.');
      }
      await this.audit(
        transaction,
        adminId,
        adminEmail,
        'USER_REINSTATED',
        'USER',
        userId,
      );
      return { id: userId, suspended: false };
    });
  }

  async listAudit() {
    return this.prisma.adminAuditLog.findMany({
      select: {
        id: true,
        adminId: true,
        actorLabel: true,
        action: true,
        targetType: true,
        targetId: true,
        reason: true,
        createdAt: true,
      },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: 100,
    });
  }

  private async audit(
    transaction: Prisma.TransactionClient,
    adminId: string,
    actorLabel: string,
    action: string,
    targetType: string,
    targetId: string,
    reason?: string,
  ) {
    await transaction.adminAuditLog.create({
      data: {
        adminId,
        actorLabel,
        action,
        targetType,
        targetId,
        ...(reason ? { reason } : {}),
      },
    });
  }

  private assertNotSelf(adminId: string, targetId: string) {
    if (adminId === targetId) {
      throw new ForbiddenException('You cannot process a case concerning you.');
    }
  }

  private requireNote(value: string | undefined, label: string): string {
    const note = value?.trim();
    if (!note || note.length > 1_000) {
      throw new BadRequestException(
        `${label} is required (maximum 1000 characters).`,
      );
    }
    return note;
  }

  private hashToken(token: string): string {
    return createHash('sha256').update(token).digest('hex');
  }
}
