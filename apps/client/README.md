# Al Durra: customer app (`durra_client`)

The store's customer app. It covers every feature of the website: catalogue, cart, wishlist, checkout, orders, reviews, account and store pages.
- Arabic is the default language; English is also available.
- Light and dark themes.

The plan is in [../../docs/BUILD-PLAN.md](../../docs/BUILD-PLAN.md), and the progress log is in [../../docs/LOG.md](../../docs/LOG.md).

## Run

Flutter is pinned with FVM. Run everything through `fvm`.

```sh
cp env/example.json env/dev.json        # env/*.json is git-ignored, except example.json
fvm flutter run --dart-define-from-file=env/dev.json
```

| Key | Meaning |
|---|---|
| `API_BASE_URL` | `fixtures` runs on the built-in in-memory API (no backend needed). Otherwise, the API root **including** `/api/v1`, e.g. `http://192.168.1.10:8000/api/v1` for a local backend (http is allowed in debug builds only). Empty: a release build asks on first launch, a debug build uses `fixtures`. An address picked on the Server screen wins over this one, except when `APP_ENV` is `prod`. |
| `WEBSITE_URL` | The public website (default `https://aldurra.eg`). Reserved for web links; nothing reads it yet. |
| `FIREBASE_ENABLED` | `false` turns push off and the app works fully. `true` needs the Firebase files below. |
| `MAPS_ENABLED` | `false` hides the address pin. Addresses without a pin still work. |

**Fixtures demo account:** `+201001234567` / `password`. Every verification code is `123456`.

## Firebase (push)

1. Add the platform files from the Firebase project. **Never commit them**; they are git-ignored.
   - `android/app/google-services.json`
   - `ios/Runner/GoogleService-Info.plist`
2. Set `"FIREBASE_ENABLED": true` in your env file.

Pushes are routed by `data.type` (`order`, `review`, `account`). See LOG.md §P6.

## Checks

From the repository root:

```sh
bash tool/check.sh                                          # format, l10n parity, analyze, all tests
cd apps/client && UI_GALLERY_OUT=build/gallery fvm flutter test test/tool/ui_gallery_test.dart   # screen PNGs
```

## Release

1. Put the upload keystore details in `android/key.properties`. The file is git-ignored.

   ```properties
   storeFile=/absolute/path/to/upload.jks
   storePassword=…
   keyAlias=upload
   keyPassword=…
   ```

   Without this file, release builds are unsigned on purpose.
2. Create `env/prod.json`, then build:

   ```sh
   fvm flutter build appbundle --release --dart-define-from-file=env/prod.json \
     --obfuscate --split-debug-info=build/symbols/android
   fvm flutter build ipa --release --dart-define-from-file=env/prod.json \
     --obfuscate --split-debug-info=build/symbols/ios
   ```

3. Keep `build/symbols/` for each release; it is needed to read crash stack traces.

Icons and the splash are generated from the DurraMark:

```sh
cd packages/durra_ui && BRAND_OUT=../../apps fvm flutter test test/tool/brand_assets_test.dart
cd apps/client && fvm dart run flutter_launcher_icons && fvm dart run flutter_native_splash:create
```

The store review account note is in [../../docs/REVIEW-ACCOUNTS.md](../../docs/REVIEW-ACCOUNTS.md).
