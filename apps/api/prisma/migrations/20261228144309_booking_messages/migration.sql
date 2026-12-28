-- CreateEnum
CREATE TYPE "MessageReportReason" AS ENUM ('SCAM_OR_OFF_PLATFORM_PAYMENT', 'PROHIBITED_ITEM', 'INSULTS_OR_HARASSMENT', 'OTHER');

-- CreateTable
CREATE TABLE "messages" (
    "id" UUID NOT NULL,
    "booking_id" UUID NOT NULL,
    "author_id" UUID NOT NULL,
    "content" VARCHAR(2000) NOT NULL,
    "read_at" TIMESTAMPTZ(3),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "messages_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "message_reports" (
    "id" UUID NOT NULL,
    "booking_id" UUID NOT NULL,
    "message_id" UUID,
    "reporter_id" UUID NOT NULL,
    "reason" "MessageReportReason" NOT NULL,
    "comment" VARCHAR(500),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "message_reports_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "messages_booking_id_created_at_id_idx" ON "messages"("booking_id", "created_at", "id");

-- CreateIndex
CREATE INDEX "messages_author_id_created_at_idx" ON "messages"("author_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "messages_id_booking_id_key" ON "messages"("id", "booking_id");

-- CreateIndex
CREATE INDEX "message_reports_booking_id_reporter_id_idx" ON "message_reports"("booking_id", "reporter_id");

-- CreateIndex
CREATE INDEX "message_reports_message_id_reporter_id_idx" ON "message_reports"("message_id", "reporter_id");

-- AddForeignKey
ALTER TABLE "messages" ADD CONSTRAINT "messages_booking_id_fkey" FOREIGN KEY ("booking_id") REFERENCES "bookings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "messages" ADD CONSTRAINT "messages_author_id_fkey" FOREIGN KEY ("author_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "message_reports" ADD CONSTRAINT "message_reports_booking_id_fkey" FOREIGN KEY ("booking_id") REFERENCES "bookings"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "message_reports" ADD CONSTRAINT "message_reports_message_id_booking_id_fkey" FOREIGN KEY ("message_id", "booking_id") REFERENCES "messages"("id", "booking_id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "message_reports" ADD CONSTRAINT "message_reports_reporter_id_fkey" FOREIGN KEY ("reporter_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
