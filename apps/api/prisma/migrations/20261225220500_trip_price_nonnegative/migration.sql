ALTER TABLE "trips"
    ADD CONSTRAINT "trips_price_per_kg_nonnegative_check"
    CHECK ("price_per_kg_cents" >= 0);
