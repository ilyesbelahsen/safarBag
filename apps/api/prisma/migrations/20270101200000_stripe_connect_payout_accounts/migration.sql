CREATE TABLE "connect_payout_accounts" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "stripe_account_id" VARCHAR(255),
    "country" CHAR(2) NOT NULL,
    "transfer_capability_status" VARCHAR(32) NOT NULL DEFAULT 'pending',
    "payout_status" VARCHAR(32) NOT NULL DEFAULT 'pending',
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL,

    CONSTRAINT "connect_payout_accounts_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "stripe_webhook_events" (
    "id" VARCHAR(255) NOT NULL,
    "type" VARCHAR(255) NOT NULL,
    "received_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "stripe_webhook_events_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "connect_payout_accounts_user_id_key" ON "connect_payout_accounts"("user_id");
CREATE UNIQUE INDEX "connect_payout_accounts_stripe_account_id_key" ON "connect_payout_accounts"("stripe_account_id");

ALTER TABLE "connect_payout_accounts"
ADD CONSTRAINT "connect_payout_accounts_user_id_fkey"
FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;
