import { PrismaService } from '../prisma/prisma.service.js';
import {
  getPublicReviewSummaries,
  reviewIsPublic,
} from './review-statistics.js';

describe('public review statistics', () => {
  it('calculates the average and count from published reviews', async () => {
    const queryRaw = vi
      .fn()
      .mockResolvedValue([
        { revieweeId: 'traveler-id', ratingTotal: 13, reviewCount: 3 },
      ]);
    const prisma = { $queryRaw: queryRaw } as unknown as PrismaService;

    const summaries = await getPublicReviewSummaries(
      prisma,
      ['traveler-id', 'traveler-id'],
      new Date('2027-01-20T12:00:00.000Z'),
    );

    expect(summaries.get('traveler-id')).toEqual({
      rating: 13 / 3,
      reviewCount: 3,
    });
    expect(queryRaw).toHaveBeenCalledTimes(1);
  });

  it('keeps an individual review hidden until reciprocity or the deadline', () => {
    const deliveredAt = new Date('2027-01-01T12:00:00.000Z');
    const beforeDeadline = new Date('2027-01-15T11:59:59.999Z');
    const atDeadline = new Date('2027-01-15T12:00:00.000Z');

    expect(reviewIsPublic(deliveredAt, false, beforeDeadline)).toBe(false);
    expect(reviewIsPublic(deliveredAt, true, beforeDeadline)).toBe(true);
    expect(reviewIsPublic(deliveredAt, false, atDeadline)).toBe(true);
    expect(reviewIsPublic(null, true, atDeadline)).toBe(false);
  });
});
