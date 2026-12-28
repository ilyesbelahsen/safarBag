-- CreateTable
CREATE TABLE "booking_delivery_codes" (
    "booking_id" UUID NOT NULL,
    "code_hash" CHAR(64),
    "expires_at" TIMESTAMPTZ(3),
    "failed_attempts" INTEGER NOT NULL DEFAULT 0,
    "successful_sends" INTEGER NOT NULL DEFAULT 0,
    "pending_send_id" UUID,
    "pending_code_hash" CHAR(64),
    "pending_started_at" TIMESTAMPTZ(3),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL,

    CONSTRAINT "booking_delivery_codes_pkey" PRIMARY KEY ("booking_id")
);

-- CreateTable
CREATE TABLE "delivery_code_email_sends" (
    "id" UUID NOT NULL,
    "booking_id" UUID NOT NULL,
    "sent_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "delivery_code_email_sends_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "booking_disputes" (
    "booking_id" UUID NOT NULL,
    "opened_by_id" UUID NOT NULL,
    "reason" VARCHAR(1000) NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "booking_disputes_pkey" PRIMARY KEY ("booking_id")
);

-- CreateIndex
CREATE INDEX "delivery_code_email_sends_booking_id_sent_at_idx" ON "delivery_code_email_sends"("booking_id", "sent_at");

-- CreateIndex
CREATE INDEX "booking_disputes_opened_by_id_created_at_idx" ON "booking_disputes"("opened_by_id", "created_at");

-- AddForeignKey
ALTER TABLE "booking_delivery_codes" ADD CONSTRAINT "booking_delivery_codes_booking_id_fkey" FOREIGN KEY ("booking_id") REFERENCES "bookings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "delivery_code_email_sends" ADD CONSTRAINT "delivery_code_email_sends_booking_id_fkey" FOREIGN KEY ("booking_id") REFERENCES "booking_delivery_codes"("booking_id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "booking_disputes" ADD CONSTRAINT "booking_disputes_booking_id_fkey" FOREIGN KEY ("booking_id") REFERENCES "bookings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "booking_disputes" ADD CONSTRAINT "booking_disputes_opened_by_id_fkey" FOREIGN KEY ("opened_by_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
