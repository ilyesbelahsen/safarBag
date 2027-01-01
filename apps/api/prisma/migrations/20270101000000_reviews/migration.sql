ALTER TYPE "PushNotificationType" ADD VALUE 'BOOKING_REVIEW_REQUESTED';

CREATE TYPE "ReviewReportResolution" AS ENUM ('REMOVED', 'REJECTED');

ALTER TABLE "bookings"
ADD COLUMN "delivered_at" TIMESTAMPTZ(3);

UPDATE "bookings"
SET "delivered_at" = "updated_at"
WHERE "status" = 'DELIVERED' AND "delivered_at" IS NULL;

CREATE INDEX "bookings_status_delivered_at_idx"
ON "bookings"("status", "delivered_at");

ALTER TABLE "admin_audit_logs"
ADD COLUMN "reason" VARCHAR(1000);

CREATE TABLE "reviews" (
    "id" UUID NOT NULL,
    "booking_id" UUID NOT NULL,
    "reviewer_id" UUID NOT NULL,
    "reviewee_id" UUID NOT NULL,
    "rating" SMALLINT NOT NULL,
    "comment" VARCHAR(500),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "removed_at" TIMESTAMPTZ(3),
    "removed_reason" VARCHAR(1000),
    CONSTRAINT "reviews_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "review_reports" (
    "id" UUID NOT NULL,
    "review_id" UUID NOT NULL,
    "reporter_id" UUID NOT NULL,
    "reason" VARCHAR(1000) NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "handled_at" TIMESTAMPTZ(3),
    "handled_by_id" UUID,
    "resolution" "ReviewReportResolution",
    "admin_note" VARCHAR(1000),
    CONSTRAINT "review_reports_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "reviews_booking_id_reviewer_id_key"
ON "reviews"("booking_id", "reviewer_id");
CREATE INDEX "reviews_reviewee_id_created_at_idx"
ON "reviews"("reviewee_id", "created_at");
CREATE INDEX "reviews_booking_id_removed_at_idx"
ON "reviews"("booking_id", "removed_at");
CREATE UNIQUE INDEX "review_reports_review_id_reporter_id_key"
ON "review_reports"("review_id", "reporter_id");
CREATE INDEX "review_reports_handled_at_created_at_idx"
ON "review_reports"("handled_at", "created_at");

ALTER TABLE "reviews"
ADD CONSTRAINT "reviews_booking_id_fkey"
FOREIGN KEY ("booking_id") REFERENCES "bookings"("id")
ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "reviews"
ADD CONSTRAINT "reviews_reviewer_id_fkey"
FOREIGN KEY ("reviewer_id") REFERENCES "users"("id")
ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "reviews"
ADD CONSTRAINT "reviews_reviewee_id_fkey"
FOREIGN KEY ("reviewee_id") REFERENCES "users"("id")
ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "review_reports"
ADD CONSTRAINT "review_reports_review_id_fkey"
FOREIGN KEY ("review_id") REFERENCES "reviews"("id")
ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "review_reports"
ADD CONSTRAINT "review_reports_reporter_id_fkey"
FOREIGN KEY ("reporter_id") REFERENCES "users"("id")
ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "review_reports"
ADD CONSTRAINT "review_reports_handled_by_id_fkey"
FOREIGN KEY ("handled_by_id") REFERENCES "users"("id")
ON DELETE SET NULL ON UPDATE CASCADE;
