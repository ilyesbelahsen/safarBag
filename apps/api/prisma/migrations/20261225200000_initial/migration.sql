-- CreateEnum
CREATE TYPE "UserIdentityStatus" AS ENUM ('UNVERIFIED', 'PENDING', 'VERIFIED', 'REJECTED');

-- CreateEnum
CREATE TYPE "TripStatus" AS ENUM ('DRAFT', 'PUBLISHED', 'PAUSED', 'CANCELLED', 'COMPLETED');

-- CreateEnum
CREATE TYPE "LuggageType" AS ENUM ('HOLD', 'CABIN');

-- CreateEnum
CREATE TYPE "BookingStatus" AS ENUM ('REQUESTED', 'ACCEPTED', 'PAID', 'PICKED_UP', 'DELIVERED', 'TRANSFERRED', 'CLOSED', 'REJECTED', 'EXPIRED', 'CANCELLED', 'DISPUTED', 'REFUNDED');

-- CreateTable
CREATE TABLE "users" (
    "id" UUID NOT NULL,
    "identity_status" "UserIdentityStatus" NOT NULL DEFAULT 'UNVERIFIED',
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "trips" (
    "id" UUID NOT NULL,
    "traveler_id" UUID NOT NULL,
    "origin_city" VARCHAR(120) NOT NULL,
    "destination_city" VARCHAR(120) NOT NULL,
    "departure_at" TIMESTAMPTZ(3) NOT NULL,
    "flight_number" VARCHAR(20),
    "total_grams" INTEGER NOT NULL,
    "remaining_grams" INTEGER NOT NULL,
    "luggage_type" "LuggageType" NOT NULL,
    "price_per_kg_cents" INTEGER NOT NULL,
    "status" "TripStatus" NOT NULL DEFAULT 'DRAFT',
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL,

    CONSTRAINT "trips_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "bookings" (
    "id" UUID NOT NULL,
    "trip_id" UUID NOT NULL,
    "sender_id" UUID NOT NULL,
    "grams" INTEGER NOT NULL,
    "status" "BookingStatus" NOT NULL DEFAULT 'REQUESTED',
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL,

    CONSTRAINT "bookings_pkey" PRIMARY KEY ("id")
);

ALTER TABLE "trips"
    ADD CONSTRAINT "trips_weight_range_check"
    CHECK ("total_grams" > 0 AND "remaining_grams" >= 0 AND "remaining_grams" <= "total_grams");

ALTER TABLE "bookings"
    ADD CONSTRAINT "bookings_grams_positive_check"
    CHECK ("grams" > 0);

-- CreateIndex
CREATE INDEX "trips_status_departure_at_idx" ON "trips"("status", "departure_at");

-- CreateIndex
CREATE INDEX "trips_traveler_id_status_idx" ON "trips"("traveler_id", "status");

-- CreateIndex
CREATE INDEX "bookings_trip_id_status_idx" ON "bookings"("trip_id", "status");

-- CreateIndex
CREATE INDEX "bookings_sender_id_created_at_idx" ON "bookings"("sender_id", "created_at");

-- AddForeignKey
ALTER TABLE "trips" ADD CONSTRAINT "trips_traveler_id_fkey" FOREIGN KEY ("traveler_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "bookings" ADD CONSTRAINT "bookings_trip_id_fkey" FOREIGN KEY ("trip_id") REFERENCES "trips"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "bookings" ADD CONSTRAINT "bookings_sender_id_fkey" FOREIGN KEY ("sender_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
