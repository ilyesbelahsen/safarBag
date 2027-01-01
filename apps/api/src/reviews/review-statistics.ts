import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';

const REVIEW_WINDOW_MS = 14 * 24 * 60 * 60 * 1_000;

export type PublicReviewSummary = {
  rating: number | null;
  reviewCount: number;
};

export async function getPublicReviewSummaries(
  prisma: PrismaService,
  userIds: string[],
  now = new Date(),
): Promise<Map<string, PublicReviewSummary>> {
  const uniqueIds = [...new Set(userIds)];
  if (uniqueIds.length === 0) return new Map();

  const releaseAt = new Date(now.getTime() - REVIEW_WINDOW_MS);
  const ids = Prisma.join(uniqueIds.map((id) => Prisma.sql`${id}::uuid`));
  const rows = await prisma.$queryRaw<
    Array<{ revieweeId: string; ratingTotal: number; reviewCount: number }>
  >(Prisma.sql`
    SELECT
      review.reviewee_id AS "revieweeId",
      SUM(review.rating)::float8 AS "ratingTotal",
      COUNT(*)::int AS "reviewCount"
    FROM reviews AS review
    INNER JOIN bookings AS booking ON booking.id = review.booking_id
    WHERE review.reviewee_id IN (${ids})
      AND review.removed_at IS NULL
      AND booking.status = 'DELIVERED'
      AND (
        booking.delivered_at <= ${releaseAt}
        OR EXISTS (
          SELECT 1
          FROM reviews AS reciprocal
          WHERE reciprocal.booking_id = booking.id
            AND reciprocal.reviewer_id = review.reviewee_id
        )
      )
    GROUP BY review.reviewee_id
  `);

  return new Map(
    rows.map((row) => [
      row.revieweeId,
      {
        rating: row.reviewCount > 0 ? row.ratingTotal / row.reviewCount : null,
        reviewCount: row.reviewCount,
      },
    ]),
  );
}

export function reviewIsPublic(
  deliveredAt: Date | null,
  reciprocalReviewExists: boolean,
  now = new Date(),
): boolean {
  return (
    deliveredAt !== null &&
    (reciprocalReviewExists ||
      deliveredAt.getTime() + REVIEW_WINDOW_MS <= now.getTime())
  );
}
