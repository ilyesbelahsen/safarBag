ALTER TABLE "bookings"
ADD COLUMN "transport_amount_cents" INTEGER,
ADD COLUMN "service_fee_cents" INTEGER,
ADD COLUMN "total_amount_cents" INTEGER;
