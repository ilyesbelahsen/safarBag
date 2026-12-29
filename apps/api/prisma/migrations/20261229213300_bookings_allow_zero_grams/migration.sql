ALTER TABLE "bookings"
    DROP CONSTRAINT "bookings_grams_positive_check",
    ADD CONSTRAINT "bookings_grams_nonnegative_check"
        CHECK ("grams" >= 0);
