import { ConflictException, ForbiddenException } from '@nestjs/common';
import { BookingStatus, UserIdentityStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { ReviewsService } from './reviews.service.js';

describe('ReviewsService access and submission rules', () => {
  const now = new Date('2027-01-10T12:00:00.000Z');
  const deliveredAt = new Date('2027-01-01T12:00:00.000Z');

  function service(booking: Record<string, unknown>) {
    const transaction = {
      booking: { findUnique: vi.fn().mockResolvedValue(booking) },
      review: { create: vi.fn().mockResolvedValue({ id: 'review-id' }) },
    };
    const prisma = {
      booking: { findUnique: vi.fn().mockResolvedValue(booking) },
      $transaction: vi.fn(
        (callback: (client: typeof transaction) => Promise<unknown>) =>
          callback(transaction),
      ),
      review: { findUnique: vi.fn(), findMany: vi.fn(), create: vi.fn() },
      reviewReport: { create: vi.fn() },
    } as unknown as PrismaService;
    return { reviews: new ReviewsService(prisma), transaction };
  }

  const booking = (overrides: Record<string, unknown> = {}) => ({
    id: 'booking-id',
    senderId: 'sender-id',
    status: BookingStatus.DELIVERED,
    deliveredAt,
    trip: { travelerId: 'traveler-id' },
    reviews: [],
    ...overrides,
  });

  it('rejects review-status access by a non-participant', async () => {
    const { reviews } = service(booking());

    await expect(
      reviews.getBookingStatus('other-user', 'booking-id', now),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('rejects submissions by a non-participant before writing a review', async () => {
    const { reviews, transaction } = service(booking());

    await expect(
      reviews.create('other-user', 'booking-id', { rating: 5 }, now),
    ).rejects.toBeInstanceOf(ForbiddenException);
    expect(transaction.review.create).not.toHaveBeenCalled();
  });

  it('rejects a second review from the same participant', async () => {
    const { reviews, transaction } = service(
      booking({ reviews: [{ id: 'existing-review' }] }),
    );

    await expect(
      reviews.create('sender-id', 'booking-id', { rating: 4 }, now),
    ).rejects.toBeInstanceOf(ConflictException);
    expect(transaction.review.create).not.toHaveBeenCalled();
  });

  it('rejects reviews at or after the 14-day deadline', async () => {
    const { reviews, transaction } = service(booking());
    const deadline = new Date(
      deliveredAt.getTime() + 14 * 24 * 60 * 60 * 1_000,
    );

    await expect(
      reviews.create('sender-id', 'booking-id', { rating: 4 }, deadline),
    ).rejects.toBeInstanceOf(ConflictException);
    expect(transaction.review.create).not.toHaveBeenCalled();
  });

  it('only lets participants see whether they submitted a review', async () => {
    const { reviews } = service(
      booking({ reviews: [{ id: 'own-review', createdAt: now }] }),
    );

    await expect(
      reviews.getBookingStatus('sender-id', 'booking-id', now),
    ).resolves.toMatchObject({
      eligible: false,
      submitted: true,
      submittedAt: now,
    });
  });

  describe('ReviewsService public received reviews', () => {
    it('only returns visible reviews for an active public profile', async () => {
      const now = new Date('2027-01-10T12:00:00.000Z');
      const visibleReview = {
        id: 'visible-review',
        bookingId: 'booking-1',
        reviewerId: 'reviewer-1',
        rating: 5,
        comment: 'Excellent',
        createdAt: now,
        booking: {
          status: BookingStatus.DELIVERED,
          deliveredAt: new Date('2027-01-09T12:00:00.000Z'),
          trip: { originCity: 'Paris', destinationCity: 'Lyon' },
          reviews: [{ reviewerId: 'traveler-id' }],
        },
        reviewer: {
          id: 'reviewer-1',
          firstName: 'Alex',
          name: null,
          identityStatus: UserIdentityStatus.VERIFIED,
          photoContentType: null,
        },
      };
      const hiddenReview = {
        ...visibleReview,
        id: 'hidden-review',
        booking: {
          ...visibleReview.booking,
          deliveredAt: new Date('2027-01-09T12:00:00.000Z'),
          reviews: [],
        },
      };
      const user = {
        findFirst: vi.fn().mockResolvedValue({ id: 'traveler-id' }),
      };
      const review = {
        findMany: vi.fn().mockResolvedValue([visibleReview, hiddenReview]),
      };
      const prisma = { user, review } as unknown as PrismaService;
      const reviews = new ReviewsService(prisma);

      const result = await reviews.listPublicReceived('traveler-id', now);

      expect(user.findFirst).toHaveBeenCalledWith({
        where: { id: 'traveler-id', deletedAt: null },
        select: { id: true },
      });
      expect(result.data.map(({ id }) => id)).toEqual(['visible-review']);
      expect(result.data[0].reviewer).toEqual({
        id: 'reviewer-1',
        firstName: 'Alex',
        name: null,
        identityVerified: true,
        profilePhotoAvailable: false,
      });
    });
  });
});
