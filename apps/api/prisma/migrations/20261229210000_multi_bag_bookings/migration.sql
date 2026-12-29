CREATE TABLE "booking_luggage_lines" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "booking_id" UUID NOT NULL,
    "luggage_option_id" UUID,
    "luggage_type" "LuggageType" NOT NULL,
    "pricing_mode" "LuggagePricingMode" NOT NULL,
    "grams" INTEGER,
    "transport_amount_cents" INTEGER NOT NULL,
    "service_fee_cents" INTEGER NOT NULL,
    "total_amount_cents" INTEGER NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "booking_luggage_lines_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "booking_luggage_lines_booking_id_fkey"
        FOREIGN KEY ("booking_id") REFERENCES "bookings"("id")
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "booking_luggage_lines_luggage_option_id_fkey"
        FOREIGN KEY ("luggage_option_id") REFERENCES "trip_luggage_options"("id")
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "booking_luggage_lines_grams_check"
        CHECK ("grams" IS NULL OR "grams" > 0),
    CONSTRAINT "booking_luggage_lines_amounts_check"
        CHECK (
            "transport_amount_cents" >= 0
            AND "service_fee_cents" >= 0
            AND "total_amount_cents" =
                "transport_amount_cents" + "service_fee_cents"
        )
);

CREATE UNIQUE INDEX "booking_luggage_lines_booking_id_luggage_type_key"
    ON "booking_luggage_lines"("booking_id", "luggage_type");
CREATE INDEX "booking_luggage_lines_luggage_option_id_idx"
    ON "booking_luggage_lines"("luggage_option_id");

ALTER TABLE "parcel_items"
    ADD COLUMN "luggage_line_id" UUID,
    ADD CONSTRAINT "parcel_items_luggage_line_id_fkey"
        FOREIGN KEY ("luggage_line_id") REFERENCES "booking_luggage_lines"("id")
        ON DELETE SET NULL ON UPDATE CASCADE;
CREATE INDEX "parcel_items_luggage_line_id_idx"
    ON "parcel_items"("luggage_line_id");

INSERT INTO "booking_luggage_lines" (
    "id",
    "booking_id",
    "luggage_option_id",
    "luggage_type",
    "pricing_mode",
    "grams",
    "transport_amount_cents",
    "service_fee_cents",
    "total_amount_cents"
)
SELECT
    gen_random_uuid(),
    booking."id",
    luggage_option."id",
    COALESCE(luggage_option."luggage_type", trip."luggage_type"),
    COALESCE(luggage_option."pricing_mode", 'PER_KILO'::"LuggagePricingMode"),
    booking."grams",
    COALESCE(booking."transport_amount_cents", 0),
    COALESCE(booking."service_fee_cents", 0),
    COALESCE(
        booking."total_amount_cents",
        COALESCE(booking."transport_amount_cents", 0)
            + COALESCE(booking."service_fee_cents", 0)
    )
FROM "bookings" AS booking
INNER JOIN "trips" AS trip ON trip."id" = booking."trip_id"
LEFT JOIN "trip_luggage_options" AS luggage_option
    ON luggage_option."id" = booking."luggage_option_id";

UPDATE "parcel_items" AS item
SET "luggage_line_id" = luggage_line."id"
FROM "booking_luggage_lines" AS luggage_line
WHERE luggage_line."booking_id" = item."booking_id";
