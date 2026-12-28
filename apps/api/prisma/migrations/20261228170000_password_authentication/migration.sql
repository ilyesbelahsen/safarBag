CREATE TYPE "UserSalutation" AS ENUM (
    'MADAME',
    'MONSIEUR',
    'PREFER_NOT_TO_SAY'
);

CREATE TYPE "EmailOtpPurpose" AS ENUM (
    'REGISTRATION',
    'PASSWORD_RESET'
);

ALTER TABLE "users"
    ADD COLUMN "first_name" VARCHAR(80),
    ADD COLUMN "last_name" VARCHAR(80),
    ADD COLUMN "birth_date" DATE,
    ADD COLUMN "salutation" "UserSalutation",
    ADD COLUMN "password_hash" VARCHAR(255),
    ADD COLUMN "email_verified_at" TIMESTAMPTZ(3);

UPDATE "users"
SET "email_verified_at" = "created_at"
WHERE "email" IS NOT NULL;

ALTER TABLE "email_otps"
    ADD COLUMN "purpose" "EmailOtpPurpose" NOT NULL DEFAULT 'REGISTRATION';

CREATE TABLE "email_verification_challenges" (
    "id" UUID NOT NULL,
    "email_key" CHAR(64) NOT NULL,
    "token_hash" CHAR(64) NOT NULL,
    "expires_at" TIMESTAMPTZ(3) NOT NULL,
    "consumed_at" TIMESTAMPTZ(3),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "email_verification_challenges_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "auth_login_attempts" (
    "id" UUID NOT NULL,
    "email_key" CHAR(64) NOT NULL,
    "ip_key" CHAR(64) NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "auth_login_attempts_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "email_verification_challenges_token_hash_key"
    ON "email_verification_challenges"("token_hash");
CREATE INDEX "email_verification_challenges_email_key_expires_at_idx"
    ON "email_verification_challenges"("email_key", "expires_at");
CREATE INDEX "email_verification_challenges_expires_at_idx"
    ON "email_verification_challenges"("expires_at");
CREATE INDEX "auth_login_attempts_email_key_created_at_idx"
    ON "auth_login_attempts"("email_key", "created_at");
CREATE INDEX "auth_login_attempts_ip_key_created_at_idx"
    ON "auth_login_attempts"("ip_key", "created_at");
CREATE INDEX "auth_login_attempts_created_at_idx"
    ON "auth_login_attempts"("created_at");
