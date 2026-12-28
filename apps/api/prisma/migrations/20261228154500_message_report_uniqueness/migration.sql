CREATE UNIQUE INDEX "message_reports_conversation_reporter_key"
ON "message_reports"("booking_id", "reporter_id")
WHERE "message_id" IS NULL;

CREATE UNIQUE INDEX "message_reports_message_reporter_key"
ON "message_reports"("message_id", "reporter_id")
WHERE "message_id" IS NOT NULL;
