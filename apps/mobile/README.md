# SafarBag mobile

SafarBag mobile includes email one-time-code sign-in, secure token storage with
automatic refresh, trip search and details, trip publication and management,
booking requests and participant actions, and a profile with identity status and
sign-out. The interface supports French and Arabic, including right-to-left
layout. Payments are not part of this mobile slice.

## Features and identity requirements

- Publish trips and review/cancel your own trips.
- Request a booking with parcel descriptions, categories, declared values, and
  recipient contact information. Review sent and received requests, then accept,
  reject, or cancel them as permitted by the API.
- Trip publication and booking requests require a `VERIFIED` identity. Email
  sign-in proves access to the email address only; it does not verify identity.
  The app explains this requirement and displays the account's current identity
  status. Identity verification itself is not performed in the app.
- From the profile, either role can request manual identity review and see the
  current state (unverified, pending, verified, or rejected). During the beta,
  review takes place outside the app; no identity documents are requested,
  uploaded, or stored. After a rejection, the user can submit a new request.
- Both sender and traveler must be verified before a traveler can accept a
  booking. The API remains authoritative for these checks and prohibited parcel
  categories.

For local development, verify a test account using the development-only API
command documented in [the API README](../api/README.md).

## Requirements

- Flutter 3.50 or newer (Dart 3.14 or newer)
- The SafarBag API running locally for sign-in and trip data

## Run

From this directory:

```sh
flutter pub get
flutter run
```

The default API URL is `http://10.0.2.2:3000/api/v1/`, which reaches the host
machine from the Android emulator. Override it at launch when needed:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1/
```

For an iOS simulator, use the host's loopback address
(`http://127.0.0.1:3000/api/v1/`). For a physical device, use an address
reachable from that device. Use HTTPS for non-local deployments.

Release APKs must use the beta keystore supplied through the
`BETA_KEYSTORE_PATH`, `BETA_KEYSTORE_PASSWORD`, `BETA_KEY_ALIAS`, and
`BETA_KEY_PASSWORD` environment variables. Keep the keystore outside Git.
The repository `.gitignore` excludes keystores and `key.properties`. See
[the beta deployment guide](../../docs/deploiement-beta.md) for local and
GitHub Actions signing setup.

## Validate

```sh
flutter analyze
flutter test
```

French and Arabic translations are in `lib/l10n/app_fr.arb` and
`lib/l10n/app_ar.arb`; regenerate them after changes with:

```sh
flutter gen-l10n
```
