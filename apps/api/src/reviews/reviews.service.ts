import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { BookingStatus, Prisma, UserIdentityStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateReviewDto } from './dto/create-review.dto.js';
import { CreateReviewReportDto } from './dto/create-review-report.dto.js';
import { reviewIsPublic } from './review-statistics.js';

@Injectable()
export class ReviewsService {
  constructor(private readonly prisma: PrismaService) {}

  async getBookingStatus(userId: string, bookingId: string, now = new Date()) {
    const booking = await this.prisma.booking.findUnique({
      where: { id: bookingId },
      select: {
        id: true,
        senderId: true,
        status: true,
        deliveredAt: true,
        trip: { select: { travelerId: true } },
        reviews: {
          where: { reviewerId: userId },
          select: { id: true, createdAt: true },
        },
      },
    });
    if (!booking) throw new NotFoundException('Booking not found.');
    this.assertParticipant(booking, userId);

    const deadlineAt = booking.deliveredAt
      ? new Date(booking.deliveredAt.getTime() + REVIEW_WINDOW_MS)
      : null;
    const ownReview = booking.reviews[0] ?? null;
    return {
      bookingId,
      eligible:
        booking.status === BookingStatus.DELIVERED &&
        deadlineAt !== null &&
        now < deadlineAt &&
        ownReview === null,
      submitted: ownReview !== null,
      submittedAt: ownReview?.createdAt ?? null,
      deadlineAt,
    };
  }

  async create(
    userId: string,
    bookingId: string,
    input: CreateReviewDto,
    now = new Date(),
  ) {
    const comment = input.comment?.trim() || null;
    if (comment && comment.length > 500) {
      throw new BadRequestException('The review comment is too long.');
    }

    try {
      return await this.prisma.$transaction(async (transaction) => {
        const booking = await transaction.booking.findUnique({
          where: { id: bookingId },
          select: {
            id: true,
            senderId: true,
            status: true,
            deliveredAt: true,
            trip: { select: { travelerId: true } },
            reviews: {
              where: { reviewerId: userId },
              select: { id: true },
            },
          },
        });
        if (!booking) throw new NotFoundException('Booking not found.');
        this.assertParticipant(booking, userId);
        if (
          booking.status !== BookingStatus.DELIVERED ||
          booking.deliveredAt === null
        ) {
          throw new ConflictException(
            'Only a delivered booking can be reviewed.',
          );
        }
        if (now >= new Date(booking.deliveredAt.getTime() + REVIEW_WINDOW_MS)) {
          throw new ConflictException('The review period has ended.');
        }
        if (booking.reviews.length > 0) {
          throw new ConflictException('A review was already submitted.');
        }

        return transaction.review.create({
          data: {
            bookingId,
            reviewerId: userId,
            revieweeId:
              booking.senderId === userId
                ? booking.trip.travelerId
                : booking.senderId,
            rating: input.rating,
            comment,
          },
          select: {
            id: true,
            bookingId: true,
            rating: true,
            comment: true,
            createdAt: true,
          },
        });
      });
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        throw new ConflictException('A review was already submitted.');
      }
      throw error;
    }
  }

  async listReceived(userId: string, now = new Date()) {
    const reviews = await this.prisma.review.findMany({
      where: { revieweeId: userId, removedAt: null },
      select: {
        id: true,
        bookingId: true,
        reviewerId: true,
        rating: true,
        comment: true,
        createdAt: true,
        booking: {
          select: {
            status: true,
            deliveredAt: true,
            trip: {
              select: { originCity: true, destinationCity: true },
            },
            reviews: { select: { reviewerId: true } },
          },
        },
        reviewer: {
          select: {
            id: true,
            firstName: true,
            name: true,
            identityStatus: true,
            photoContentType: true,
          },
        },
      },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
    });
    return {
      data: reviews
        .filter(
          (review) =>
            review.booking.status === BookingStatus.DELIVERED &&
            reviewIsPublic(
              review.booking.deliveredAt,
              review.booking.reviews.some(
                (reciprocal) => reciprocal.reviewerId === userId,
              ),
              now,
            ),
        )
        .map((review) => ({
          id: review.id,
          bookingId: review.bookingId,
          rating: review.rating,
          comment: review.comment,
          createdAt: review.createdAt,
          published: true,
          reviewer: this.toPublicPerson(review.reviewer),
          trip: review.booking.trip,
        })),
    };
  }

  async listPublicReceived(userId: string, now = new Date()) {
    const traveler = await this.prisma.user.findFirst({
      where: { id: userId, deletedAt: null },
      select: { id: true },
    });
    if (!traveler) {
      throw new NotFoundException('Traveler not found.');
    }
    return this.listReceived(userId, now);
  }

  async listGiven(userId: string, now = new Date()) {
    const reviews = await this.prisma.review.findMany({
      where: { reviewerId: userId },
      select: {
        id: true,
        bookingId: true,
        revieweeId: true,
        rating: true,
        comment: true,
        createdAt: true,
        removedAt: true,
        booking: {
          select: {
            status: true,
            deliveredAt: true,
            trip: {
              select: { originCity: true, destinationCity: true },
            },
            reviews: { select: { reviewerId: true } },
          },
        },
        reviewee: {
          select: {
            id: true,
            firstName: true,
            name: true,
            identityStatus: true,
            photoContentType: true,
          },
        },
      },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: 100,
    });
    return {
      data: reviews.map((review) => ({
        id: review.id,
        bookingId: review.bookingId,
        rating: review.rating,
        comment: review.comment,
        createdAt: review.createdAt,
        removed: review.removedAt !== null,
        published:
          review.removedAt === null &&
          review.booking.status === BookingStatus.DELIVERED &&
          reviewIsPublic(
            review.booking.deliveredAt,
            review.booking.reviews.some(
              (reciprocal) => reciprocal.reviewerId === review.revieweeId,
            ),
            now,
          ),
        reviewee: this.toPublicPerson(review.reviewee),
        trip: review.booking.trip,
      })),
    };
  }

  async report(
    reporterId: string,
    reviewId: string,
    input: CreateReviewReportDto,
    now = new Date(),
  ) {
    const reason = input.reason.trim();
    if (reason.length < 3 || reason.length > 1_000) {
      throw new BadRequestException('The report reason is invalid.');
    }
    const review = await this.prisma.review.findUnique({
      where: { id: reviewId },
      select: {
        reviewerId: true,
        revieweeId: true,
        removedAt: true,
        booking: {
          select: {
            status: true,
            deliveredAt: true,
            reviews: { select: { reviewerId: true } },
          },
        },
      },
    });
    if (
      !review ||
      review.removedAt !== null ||
      review.booking.status !== BookingStatus.DELIVERED ||
      !reviewIsPublic(
        review.booking.deliveredAt,
        review.booking.reviews.some(
          (reciprocal) => reciprocal.reviewerId === review.revieweeId,
        ),
        now,
      )
    ) {
      throw new NotFoundException('Review not found.');
    }
    if (review.reviewerId === reporterId) {
      throw new ForbiddenException('You cannot report your own review.');
    }

    try {
      return await this.prisma.reviewReport.create({
        data: { reviewId, reporterId, reason },
        select: { id: true, reviewId: true, createdAt: true },
      });
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        throw new ConflictException('This review has already been reported.');
      }
      throw error;
    }
  }

  private assertParticipant(
    booking: {
      senderId: string;
      trip: { travelerId: string };
    },
    userId: string,
  ) {
    if (booking.senderId !== userId && booking.trip.travelerId !== userId) {
      throw new ForbiddenException(
        'Only the booking participants can review this booking.',
      );
    }
  }

  private toPublicPerson(person: {
    id: string;
    firstName: string | null;
    name: string | null;
    identityStatus: UserIdentityStatus;
    photoContentType: string | null;
  }) {
    return {
      id: person.id,
      firstName: person.firstName,
      name: person.name,
      identityVerified: person.identityStatus === UserIdentityStatus.VERIFIED,
      profilePhotoAvailable: person.photoContentType !== null,
    };
  }
}

const REVIEW_WINDOW_MS = 14 * 24 * 60 * 60 * 1_000;
