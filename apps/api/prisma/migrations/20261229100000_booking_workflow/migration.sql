ALTER TYPE "BookingStatus" ADD VALUE 'REFUSED_AT_INSPECTION';

ALTER TABLE "trips"
ADD COLUMN "instant_booking" BOOLEAN NOT NULL DEFAULT false;

ALTER TABLE "bookings"
ALTER COLUMN "expires_at" DROP NOT NULL,
ADD COLUMN "sender_viewed_at" TIMESTAMPTZ(3),
ADD COLUMN "inspection_refusal_reason" VARCHAR(1000);

UPDATE "bookings"
SET "sender_viewed_at" = "updated_at"
WHERE "status" <> 'REQUESTED'::"BookingStatus";

CREATE INDEX "bookings_sender_viewed_at_status_idx"
ON "bookings"("sender_id", "sender_viewed_at", "status");

CREATE INDEX "messages_conversation_id_read_at_author_id_idx"
ON "messages"("conversation_id", "read_at", "author_id");
