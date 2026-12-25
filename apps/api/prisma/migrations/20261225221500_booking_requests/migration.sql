-- CreateEnum
CREATE TYPE "ParcelCategory" AS ENUM ('CLOTHING', 'BOOKS', 'ELECTRONICS', 'TOYS', 'PERSONAL_EFFECTS', 'OTHER', 'DANGEROUS_LIQUIDS', 'BATTERIES', 'MEDICINES', 'CASH', 'TOBACCO', 'ALCOHOL', 'PERISHABLE_FOOD', 'WEAPONS', 'NARCOTICS', 'COUNTERFEITS', 'SEALED_LETTERS');

-- AlterTable
ALTER TABLE "bookings" ADD COLUMN     "declared_value_cents" INTEGER,
ADD COLUMN     "expires_at" TIMESTAMPTZ(3);

UPDATE "bookings"
SET "declared_value_cents" = 0,
    "expires_at" = "created_at" + INTERVAL '24 hours';

ALTER TABLE "bookings"
ALTER COLUMN "declared_value_cents" SET NOT NULL,
ALTER COLUMN "expires_at" SET NOT NULL;

-- CreateTable
CREATE TABLE "recipients" (
    "id" UUID NOT NULL,
    "booking_id" UUID NOT NULL,
    "name" VARCHAR(120) NOT NULL,
    "email" VARCHAR(254),
    "phone" VARCHAR(20),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "recipients_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "parcel_items" (
    "id" UUID NOT NULL,
    "booking_id" UUID NOT NULL,
    "description" VARCHAR(500) NOT NULL,
    "category" "ParcelCategory" NOT NULL,
    "declared_value_cents" INTEGER NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "parcel_items_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "recipients_booking_id_key" ON "recipients"("booking_id");

-- CreateIndex
CREATE INDEX "parcel_items_booking_id_idx" ON "parcel_items"("booking_id");

-- CreateIndex
CREATE INDEX "bookings_status_expires_at_idx" ON "bookings"("status", "expires_at");

-- AddForeignKey
ALTER TABLE "recipients" ADD CONSTRAINT "recipients_booking_id_fkey" FOREIGN KEY ("booking_id") REFERENCES "bookings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "parcel_items" ADD CONSTRAINT "parcel_items_booking_id_fkey" FOREIGN KEY ("booking_id") REFERENCES "bookings"("id") ON DELETE CASCADE ON UPDATE CASCADE;
