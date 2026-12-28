ALTER TABLE "trips"
    ADD COLUMN "departure_local_at" VARCHAR(16),
    ADD COLUMN "arrival_local_at" VARCHAR(16);

CREATE TABLE "conversations" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "trip_id" UUID NOT NULL,
    "sender_id" UUID NOT NULL,
    "traveler_id" UUID NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "conversations_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "conversations_distinct_participants_check"
        CHECK ("sender_id" <> "traveler_id")
);

INSERT INTO "conversations" ("trip_id", "sender_id", "traveler_id", "created_at")
SELECT booking."trip_id", booking."sender_id", trip."traveler_id",
       MIN(booking."created_at")
FROM "bookings" AS booking
INNER JOIN "trips" AS trip ON trip."id" = booking."trip_id"
GROUP BY booking."trip_id", booking."sender_id", trip."traveler_id";

CREATE UNIQUE INDEX "conversations_trip_id_sender_id_key"
    ON "conversations"("trip_id", "sender_id");
CREATE INDEX "conversations_sender_id_created_at_idx"
    ON "conversations"("sender_id", "created_at");
CREATE INDEX "conversations_traveler_id_created_at_idx"
    ON "conversations"("traveler_id", "created_at");

ALTER TABLE "conversations"
    ADD CONSTRAINT "conversations_trip_id_fkey"
        FOREIGN KEY ("trip_id") REFERENCES "trips"("id")
        ON DELETE RESTRICT ON UPDATE CASCADE,
    ADD CONSTRAINT "conversations_sender_id_fkey"
        FOREIGN KEY ("sender_id") REFERENCES "users"("id")
        ON DELETE RESTRICT ON UPDATE CASCADE,
    ADD CONSTRAINT "conversations_traveler_id_fkey"
        FOREIGN KEY ("traveler_id") REFERENCES "users"("id")
        ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "bookings" ADD COLUMN "conversation_id" UUID;
UPDATE "bookings" AS booking
SET "conversation_id" = conversation."id"
FROM "conversations" AS conversation
WHERE conversation."trip_id" = booking."trip_id"
  AND conversation."sender_id" = booking."sender_id";
ALTER TABLE "bookings"
    ALTER COLUMN "conversation_id" SET NOT NULL,
    ADD CONSTRAINT "bookings_conversation_id_fkey"
        FOREIGN KEY ("conversation_id") REFERENCES "conversations"("id")
        ON DELETE RESTRICT ON UPDATE CASCADE;
CREATE INDEX "bookings_conversation_id_idx" ON "bookings"("conversation_id");

ALTER TABLE "messages" ADD COLUMN "conversation_id" UUID;
UPDATE "messages" AS message
SET "conversation_id" = booking."conversation_id"
FROM "bookings" AS booking
WHERE booking."id" = message."booking_id";
ALTER TABLE "message_reports"
    DROP CONSTRAINT "message_reports_message_id_booking_id_fkey";
DROP INDEX "messages_id_booking_id_key";
ALTER TABLE "messages"
    ALTER COLUMN "conversation_id" SET NOT NULL,
    DROP CONSTRAINT "messages_booking_id_fkey",
    DROP COLUMN "booking_id",
    ADD CONSTRAINT "messages_conversation_id_fkey"
        FOREIGN KEY ("conversation_id") REFERENCES "conversations"("id")
        ON DELETE CASCADE ON UPDATE CASCADE;
CREATE UNIQUE INDEX "messages_id_conversation_id_key"
    ON "messages"("id", "conversation_id");
CREATE INDEX "messages_conversation_id_created_at_id_idx"
    ON "messages"("conversation_id", "created_at", "id");

ALTER TABLE "message_reports" ADD COLUMN "conversation_id" UUID;
UPDATE "message_reports" AS report
SET "conversation_id" = booking."conversation_id"
FROM "bookings" AS booking
WHERE booking."id" = report."booking_id";
DROP INDEX "message_reports_conversation_reporter_key";
DROP INDEX "message_reports_message_reporter_key";
DROP INDEX "message_reports_booking_id_reporter_id_idx";
DROP INDEX "message_reports_message_id_reporter_id_idx";
ALTER TABLE "message_reports"
    ALTER COLUMN "conversation_id" SET NOT NULL,
    DROP CONSTRAINT "message_reports_booking_id_fkey",
    DROP COLUMN "booking_id",
    ADD CONSTRAINT "message_reports_conversation_id_fkey"
        FOREIGN KEY ("conversation_id") REFERENCES "conversations"("id")
        ON DELETE CASCADE ON UPDATE CASCADE,
    ADD CONSTRAINT "message_reports_message_id_conversation_id_fkey"
        FOREIGN KEY ("message_id", "conversation_id")
        REFERENCES "messages"("id", "conversation_id")
        ON DELETE CASCADE ON UPDATE CASCADE;

CREATE INDEX "message_reports_conversation_id_reporter_id_idx"
    ON "message_reports"("conversation_id", "reporter_id");
CREATE INDEX "message_reports_message_id_reporter_id_idx"
    ON "message_reports"("message_id", "reporter_id");
CREATE UNIQUE INDEX "message_reports_conversation_reporter_key"
    ON "message_reports"("conversation_id", "reporter_id")
    WHERE "message_id" IS NULL;
CREATE UNIQUE INDEX "message_reports_message_reporter_key"
    ON "message_reports"("message_id", "reporter_id")
    WHERE "message_id" IS NOT NULL;

CREATE TABLE "user_blocks" (
    "blocker_id" UUID NOT NULL,
    "blocked_id" UUID NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "user_blocks_pkey" PRIMARY KEY ("blocker_id", "blocked_id"),
    CONSTRAINT "user_blocks_distinct_users_check"
        CHECK ("blocker_id" <> "blocked_id"),
    CONSTRAINT "user_blocks_blocker_id_fkey"
        FOREIGN KEY ("blocker_id") REFERENCES "users"("id")
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "user_blocks_blocked_id_fkey"
        FOREIGN KEY ("blocked_id") REFERENCES "users"("id")
        ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE INDEX "user_blocks_blocked_id_created_at_idx"
    ON "user_blocks"("blocked_id", "created_at");
