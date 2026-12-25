# SafarBag mobile

The first mobile slice includes email one-time-code sign-in, secure token storage
with automatic refresh, trip search/results/details, and a profile with identity
status and sign-out. The interface supports French and Arabic, including
right-to-left layout.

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
