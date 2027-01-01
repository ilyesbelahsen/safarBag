# Stripe Connect payout accounts (test mode)

This lot lets a traveler create and complete a Stripe Connect recipient account
inside SafarBag. It does not collect payments, create charges or transfers, or
initiate payouts. Stripe API and publishable keys are validated as test-mode
keys; live-mode credentials and webhook events are rejected.

## API environment

Set these variables in the API environment, not in source control:

| Variable | Required value |
| --- | --- |
| `STRIPE_SECRET_KEY` | Stripe test-mode secret key (`sk_test_…`). Never use `sk_live_…`. |
| `STRIPE_PUBLISHABLE_KEY` | Matching test-mode publishable key (`pk_test_…`). |
| `STRIPE_WEBHOOK_SECRET` | Signing secret (`whsec_…`) for the test-mode event destination. |
| `STRIPE_PLATFORM_COUNTRY` | Uppercase ISO 3166-1 alpha-2 country code for the platform. |
| `STRIPE_CONNECT_ACCOUNT_COUNTRIES` | Comma-separated uppercase ISO country codes enabled for traveler accounts; must include the platform country. |

Stripe configuration is all-or-nothing. The API refuses to start if a supplied
secret key is live-mode or if the keys, webhook secret, and country settings
are incomplete or invalid.

Stripe's current [Accounts v2 Account Token guidance](https://docs.stripe.com/connect/account-tokens)
requires French platforms to use an Account Token for the listed account
properties when the connected account has a `merchant` configuration or the
request adds one. This flow creates recipient-only accounts and never sends
`merchant` or `account_token`, so that French-platform Account Token
requirement does not apply to this account creation request. Keep the
recipient-only configuration invariant when extending this flow.

## Stripe Dashboard and webhook

1. Enable Connect for the platform in Stripe test mode and configure the
   platform country to match `STRIPE_PLATFORM_COUNTRY`. Complete any platform
   identity verification and acknowledge Stripe's requirement-collection and
   loss-liability responsibilities before creating connected accounts.
2. Use Connect Accounts v2. The API creates recipient accounts with the
   `stripe_balance.stripe_transfers` capability only, disables the Stripe
   Dashboard, and does not request merchant/payment capabilities.
3. Create a test-mode **Events v2** destination for
   `https://<api-host>/api/v1/stripe/webhook` and subscribe to:
   - `v2.core.account.updated`
   - `v2.core.account.closed`
   - `v2.core.account[configuration.recipient].capability_status_updated`
4. Put that destination's signing secret in `STRIPE_WEBHOOK_SECRET`. For local
   development, Stripe CLI can forward test events to
   `http://localhost:3000/api/v1/stripe/webhook`; use the CLI-provided signing
   secret only in the local API environment.

The endpoint verifies Stripe's signature against the unmodified request body.
It rejects live-mode events and records each event ID transactionally so
retries do not apply the account update twice.

## Platform responsibilities

The embedded Account Onboarding component is hosted in SafarBag's iOS and
Android apps. Disabling Stripe user authentication means SafarBag must collect
and maintain the information Stripe requires for identity verification and
account compliance. Configure `fees_collector` and `losses_collector` as the
application and set `dashboard` to `none`, as the API does. Stripe derives
`requirements_collector=application` from this combination; it is not set
directly in the request. The platform collects requirements and is responsible
for Stripe fees and negative connected-account balances. Confirm how the Stripe
service agreement and privacy disclosures are presented and accepted in the
chosen account setup. Review the applicable Stripe terms, disclosures, and
country availability before enabling any real users. See Stripe's current
[Accounts v2 responsibility guidance](https://docs.stripe.com/connect/accounts-v2/connected-account-configuration).

The platform must also keep its Connect onboarding configuration, country
allowlist, event destination, and test credentials out of mobile bundles and
version control. Only the publishable test key is sent to the mobile app; the
secret key and webhook signing secret remain server-side.

## Native app setup

- iOS uses Stripe's official `StripeConnect` Swift package through
  `stripe-ios-spm` (27.2.0) and requires camera-use text for identity capture.
- Android uses Stripe's official `com.stripe:connect` SDK (24.3.0), declares
  camera access in the manifest, and relies on the SDK to request runtime
  permission when needed. Its component manager is retained in an Activity
  `ViewModel` across configuration changes.
- Both native bridges request a fresh Account Session client secret from the
  authenticated API for the embedded onboarding component. Never persist or
  log the client secret.

Build and exercise the native onboarding flow on both platforms with test
accounts before release. This Windows development environment cannot build or
run the iOS app; use Xcode on macOS to validate the iOS package and camera flow.
