CREATE TYPE "PushDevicePlatform" AS ENUM ('IOS', 'ANDROID');
CREATE TYPE "PushDeviceLocale" AS ENUM ('FR', 'AR');
CREATE TYPE "PushNotificationType" AS ENUM (
    'MESSAGE_RECEIVED',
    'BOOKING_REQUESTED',
    'BOOKING_ACCEPTED',
    'BOOKING_REFUSED',
    'BOOKING_CANCELLED',
    'BOOKING_PICKED_UP',
    'BOOKING_DELIVERED',
    'BOOKING_DISPUTED',
    'BOOKING_DISPUTE_RESOLVED'
);

ALTER TABLE "users"
ADD COLUMN "push_messages" BOOLEAN NOT NULL DEFAULT true,
ADD COLUMN "push_booking_updates" BOOLEAN NOT NULL DEFAULT true;

CREATE TABLE "push_devices" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "user_id" UUID NOT NULL,
    "token" VARCHAR(4096) NOT NULL,
    "platform" "PushDevicePlatform" NOT NULL,
    "locale" "PushDeviceLocale" NOT NULL DEFAULT 'FR',
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL,

    CONSTRAINT "push_devices_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "push_notification_outbox" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "recipient_id" UUID NOT NULL,
    "type" "PushNotificationType" NOT NULL,
    "booking_id" UUID,
    "trip_id" UUID,
    "conversation_id" UUID,
    "attempts" INTEGER NOT NULL DEFAULT 0,
    "available_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "locked_until" TIMESTAMPTZ(3),
    "delivered_at" TIMESTAMPTZ(3),
    "last_error" VARCHAR(200),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "push_notification_outbox_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "push_devices_token_key" ON "push_devices"("token");
CREATE INDEX "push_devices_user_id_idx" ON "push_devices"("user_id");
CREATE INDEX "push_notification_outbox_delivered_at_available_at_locked_until_idx"
ON "push_notification_outbox"("delivered_at", "available_at", "locked_until");
CREATE INDEX "push_notification_outbox_recipient_id_created_at_idx"
ON "push_notification_outbox"("recipient_id", "created_at");

ALTER TABLE "push_devices"
ADD CONSTRAINT "push_devices_user_id_fkey"
FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "push_notification_outbox"
ADD CONSTRAINT "push_notification_outbox_recipient_id_fkey"
FOREIGN KEY ("recipient_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
