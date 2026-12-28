ALTER TABLE "users"
  ADD COLUMN "name" VARCHAR(120),
  ADD COLUMN "phone" VARCHAR(20),
  ADD COLUMN "postal_address" VARCHAR(500),
  ADD COLUMN "description" VARCHAR(500),
  ADD COLUMN "profile_photo" BYTEA,
  ADD COLUMN "photo_content_type" VARCHAR(32),
  ADD COLUMN "email_product_updates" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "email_promotions" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "deleted_at" TIMESTAMPTZ(3);

ALTER TABLE "booking_disputes"
  ADD COLUMN "closed_at" TIMESTAMPTZ(3);

ALTER TABLE "message_reports"
  ADD COLUMN "handled_at" TIMESTAMPTZ(3);
