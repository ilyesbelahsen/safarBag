CREATE TYPE "UserRole" AS ENUM ('USER', 'ADMIN');
CREATE TYPE "MessageReportResolution" AS ENUM ('TREATED', 'REJECTED');
CREATE TYPE "BookingDisputeOutcome" AS ENUM ('DELIVERED', 'CANCELLED');

ALTER TABLE "users"
  ADD COLUMN "identity_review_reason" VARCHAR(1000),
  ADD COLUMN "role" "UserRole" NOT NULL DEFAULT 'USER',
  ADD COLUMN "suspended_at" TIMESTAMPTZ(3),
  ADD COLUMN "suspension_reason" VARCHAR(1000),
  ADD COLUMN "suspended_by_id" UUID;

ALTER TABLE "users"
  ADD CONSTRAINT "users_suspended_by_id_fkey"
  FOREIGN KEY ("suspended_by_id") REFERENCES "users"("id")
  ON DELETE SET NULL ON UPDATE CASCADE;

CREATE INDEX "users_role_suspended_at_idx" ON "users"("role", "suspended_at");

ALTER TABLE "bookings" ADD COLUMN "picked_up_at" TIMESTAMPTZ(3);

UPDATE "bookings"
SET "picked_up_at" = "updated_at"
WHERE "status" IN ('PICKED_UP', 'DISPUTED', 'DELIVERED', 'TRANSFERRED', 'CLOSED');

ALTER TABLE "booking_disputes"
  ADD COLUMN "outcome" "BookingDisputeOutcome",
  ADD COLUMN "internal_note" VARCHAR(1000),
  ADD COLUMN "closed_by_id" UUID;

ALTER TABLE "booking_disputes"
  ADD CONSTRAINT "booking_disputes_closed_by_id_fkey"
  FOREIGN KEY ("closed_by_id") REFERENCES "users"("id")
  ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE "message_reports"
  ADD COLUMN "resolution" "MessageReportResolution",
  ADD COLUMN "admin_note" VARCHAR(1000),
  ADD COLUMN "handled_by_id" UUID;

ALTER TABLE "message_reports"
  ADD CONSTRAINT "message_reports_handled_by_id_fkey"
  FOREIGN KEY ("handled_by_id") REFERENCES "users"("id")
  ON DELETE SET NULL ON UPDATE CASCADE;

CREATE TABLE "admin_sessions" (
  "id" UUID NOT NULL,
  "user_id" UUID NOT NULL,
  "token_hash" CHAR(64) NOT NULL,
  "expires_at" TIMESTAMPTZ(3) NOT NULL,
  "revoked_at" TIMESTAMPTZ(3),
  "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "admin_sessions_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "admin_sessions_user_id_fkey" FOREIGN KEY ("user_id")
    REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX "admin_sessions_token_hash_key" ON "admin_sessions"("token_hash");
CREATE INDEX "admin_sessions_user_id_expires_at_idx" ON "admin_sessions"("user_id", "expires_at");
CREATE INDEX "admin_sessions_expires_at_idx" ON "admin_sessions"("expires_at");

CREATE TABLE "admin_audit_logs" (
  "id" UUID NOT NULL,
  "admin_id" UUID,
  "actor_label" VARCHAR(254) NOT NULL,
  "action" VARCHAR(80) NOT NULL,
  "target_type" VARCHAR(80) NOT NULL,
  "target_id" VARCHAR(80) NOT NULL,
  "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "admin_audit_logs_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "admin_audit_logs_admin_id_fkey" FOREIGN KEY ("admin_id")
    REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE INDEX "admin_audit_logs_created_at_idx" ON "admin_audit_logs"("created_at");
CREATE INDEX "admin_audit_logs_target_type_target_id_created_at_idx"
  ON "admin_audit_logs"("target_type", "target_id", "created_at");
