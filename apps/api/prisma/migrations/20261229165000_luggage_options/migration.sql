ALTER TYPE "LuggageType" ADD VALUE 'BACKPACK';

CREATE TYPE "LuggagePricingMode" AS ENUM ('FULL', 'PER_KILO');

CREATE TABLE "trip_luggage_options" (
    "id" UUID NOT NULL,
    "trip_id" UUID NOT NULL,
    "luggage_type" "LuggageType" NOT NULL,
    "pricing_mode" "LuggagePricingMode" NOT NULL,
    "max_grams" INTEGER,
    "total_grams" INTEGER,
    "remaining_grams" INTEGER,
    "price_per_bag_cents" INTEGER,
    "price_per_kg_cents" INTEGER,
    "is_booked" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL,

    CONSTRAINT "trip_luggage_options_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "trip_luggage_options_trip_id_fkey"
        FOREIGN KEY ("trip_id") REFERENCES "trips"("id")
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "trip_luggage_options_capacity_check" CHECK (
        (
            "pricing_mode" = 'FULL'
            AND "max_grams" IS NOT NULL
            AND "max_grams" > 0
            AND "total_grams" IS NULL
            AND "remaining_grams" IS NULL
            AND "price_per_bag_cents" IS NOT NULL
            AND "price_per_bag_cents" >= 0
            AND "price_per_kg_cents" IS NULL
        )
        OR
        (
            "pricing_mode" = 'PER_KILO'
            AND "max_grams" IS NULL
            AND "total_grams" IS NOT NULL
            AND "total_grams" > 0
            AND "remaining_grams" IS NOT NULL
            AND "remaining_grams" BETWEEN 0 AND "total_grams"
            AND "price_per_bag_cents" IS NULL
            AND "price_per_kg_cents" IS NOT NULL
            AND "price_per_kg_cents" >= 0
            AND NOT "is_booked"
        )
    )
);

CREATE UNIQUE INDEX "trip_luggage_options_trip_id_luggage_type_key"
    ON "trip_luggage_options"("trip_id", "luggage_type");
CREATE INDEX "trip_luggage_options_trip_id_pricing_mode_idx"
    ON "trip_luggage_options"("trip_id", "pricing_mode");

INSERT INTO "trip_luggage_options" (
    "id",
    "trip_id",
    "luggage_type",
    "pricing_mode",
    "total_grams",
    "remaining_grams",
    "price_per_kg_cents",
    "updated_at"
)
SELECT
    gen_random_uuid(),
    "id",
    "luggage_type",
    'PER_KILO',
    "total_grams",
    "remaining_grams",
    "price_per_kg_cents",
    CURRENT_TIMESTAMP
FROM "trips";

ALTER TABLE "bookings"
    ADD COLUMN "luggage_option_id" UUID;

UPDATE "bookings" AS booking
SET "luggage_option_id" = luggage_option."id"
FROM "trip_luggage_options" AS luggage_option
WHERE luggage_option."trip_id" = booking."trip_id"
  AND luggage_option."luggage_type" = (
      SELECT trip."luggage_type"
      FROM "trips" AS trip
      WHERE trip."id" = booking."trip_id"
  );

CREATE INDEX "bookings_luggage_option_id_idx"
    ON "bookings"("luggage_option_id");

ALTER TABLE "bookings"
    ADD CONSTRAINT "bookings_luggage_option_id_fkey"
    FOREIGN KEY ("luggage_option_id") REFERENCES "trip_luggage_options"("id")
    ON DELETE RESTRICT ON UPDATE CASCADE;
