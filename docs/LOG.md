# Build log

One entry per phase of [BUILD-PLAN.md](BUILD-PLAN.md) §12: what was built, decisions taken, and notes for the backend.

The gate for every phase is `bash tool/check.sh`, which runs:
- `pub get`;
- Arabic/English key parity;
- `dart format`;
- `flutter analyze` with zero issues;
- the tests of `durra_core`, `durra_ui`, `durra_push`, `durra_server`, `apps/client` and `apps/delivery`.

---

## P0. Foundation

- A pub workspace pinned to Flutter 3.50.1 with FVM (`.fvmrc`), containing:
  - `packages/durra_core` (network, errors, storage, helpers);
  - `packages/durra_ui` (tokens, theme, components, brand painters);
  - `apps/client` and `apps/delivery`.
- `durra_core`:
  - `ConfigurationInterceptor` sends the headers in plan §4.1 and handles the global 401 and 426 responses.
  - Failures are mapped from the API error envelope; every status and code is tested.
  - Tolerant `Json`, `Paged<T>`, `Money` (in the website's format), E.164 `Phone`, `StoreDate` (Cairo wall clock) and `AppInfo`.
  - A log interceptor that redacts passwords, codes and tokens.
- `durra_ui`:
  - The website's colour tokens, tested to match `app.css` exactly and for contrast ≥ 4.5:1.
  - Type, `AppSize` and `AppMotion` (honours reduced motion).
  - The `DurraMark` geometry, with the facet-assembly splash (6.3 A, goldens), `DurraLoader` and `DurraRefresh`.
- Both apps:
  - `AppGate` runs config, then the update-required screen (426), then session restore.
  - The native splash is on night `#12100F`.
  - Launcher icons are rendered from the DurraMark by `packages/durra_ui/test/tool/brand_assets_test.dart`: gold on night for the client, night on gold for the driver.
- **Decision:** Arabic is the default locale; English is the second. The plan's tie-break followed the website.

## P1. Client catalogue

- Home, shop and listing (filters and sort), search, brands, and the product page (gallery, variants, specs, reviews).
- Guest wishlist hearts, `DurraImage` with the DeviceArt fallback, a skeleton on every screen, and `DurraRefresh` everywhere.
- The client runs in **fixtures mode** (`API_BASE_URL=fixtures`): an in-memory API built from the handoff examples.

## P2. Client cart and accounts

- The guest token and the cart (promo code, free-delivery bar).
- The add-to-cart flight (6.3 D) and the wishlist burst (6.3 E).
- Sign-in, register with a code, forgot password (by phone or email), session restore, forced logout and complete-account (`set_phone`).
- A guest cart and wishlist merge on sign-in.
- Every error code maps to `errors.<code>`, with the website's wording.

## P3. Client checkout and orders

- Checkout: addresses, governorate fees (requoted on change), payment and placing the order, with the Durra box seal (6.3 F).
- The confirmation screen, the orders list and the order page with the route strip (6.3 G).
- Cancel, the reorder sheet, and writing or editing a review.
- `test/flows/checkout_orders_flow_test.dart` covers placing, cancelling, reordering, validation errors, not found, and the address book with its limit.

## P4. Client account and store pages

- Profile, phone and email change, password change and first password, the address book, language and theme, sign-in methods, and delete account.
- About, branches, FAQ, contact, the policies and the help sheet.

## P5. The delivery app

- **Sign-in:** phone and password. Errors are mapped for failed, throttled (after 5 tries) and deactivated accounts.
- **Orders:**
  - A night header with the greeting, a DRIVER badge and three stats (out now, cash to collect, total).
  - Sections animate rows in and out with `AnimatedRows`.
  - The list refreshes when the app resumes.
- **Order screen:**
  - Cards for the customer (call, plus navigate with Google Maps or Waze), cash to collect, the delivery photo, the items and meta.
  - **Swipe to confirm** (6.3 H) for each step. It is RTL-aware, springs back and shakes on failure, and has a semantics action for screen readers.
- **Delivered** (6.3 I), **couldn't deliver** (6.3 J: reason sheet, note, reported scene) and **out for delivery** (6.3 K).
- History, cash held, and settlements.
- Profile: language, theme, a privacy note, and sign-out.
- An offline banner on connectivity loss.
- **Step rules** (plan §8.3):

  | Case | Behaviour |
  |---|---|
  | `OutcomeUnknownFailure` (timeout on a write) | Retried once. Repeated moves are idempotent server-side. |
  | `driver.notAssigned` | The order is removed and the screen closes as reassigned. |
  | `order.transitionNotAllowed` | The order reloads. |
  | 404 | The screen closes as not found. |
  | `delivery.photoRequired` | The delivered swipe stays locked until a photo is uploaded. Photos over 8 MB are refused before upload. |

- **Privacy:**
  - Customer details live in memory only.
  - They are cleared on sign-out and on any 401.
  - The log interceptor redacts them.
  - A test asserts that nothing about the customer reaches `CacheStorage` or `SecureStorage`.
- Demo driver in fixtures: `01112345678` / `password`.

## P6. Push (both apps)

- A new package, `packages/durra_push`, contains:
  - `PushService`;
  - `FirebasePushService`, with Android channels `orders` (default importance) and `driver_urgent` (high importance);
  - `DisabledPushService`;
  - `FakePushService` for tests;
  - `PushMessage.fromData`.
- **Off by default** (`FIREBASE_ENABLED=false`). With the flag off, `DisabledPushService` is used and nothing breaks.
- **Registration:**
  - Endpoints: `POST /me/devices` (client) and `POST /driver/me/devices` (driver).
  - Triggers: after sign-in, on token refresh, and on launch when signed in.
  - Sign-out sends `device_token`.
- **Foreground:** the `TopCard` overlay in `durra_ui`, which drops from the top and can be swiped up to dismiss.
- **Driver:**
  - `assigned` reloads the list.
  - `unassigned` removes the order.
  - `cancelled` reloads the list and shows the blocking `CancelledAlert`, with an urgent haptic.
- **Taps** are routed by `data.type`:

  | `data.type` | Opens |
  |---|---|
  | `order` | The order |
  | `review` | The product |
  | `account` | The account tab |
  | `driver_order` | The driver order |

- **Permission:** asked after the first placed order (client) or the first sign-in (driver), with an explanation sheet first. It is never asked at launch.

## P7. Polish and release readiness

- Release signing:
  - Both apps read `android/key.properties` (which git ignores).
  - Without that file, release builds are **unsigned** rather than debug-signed, so they can't be uploaded by mistake.
- Android Gradle: `compileSdk = 37` and core library desugaring (`desugar_jdk_libs` 2.1.5). Both are required by `flutter_local_notifications` 23 and `androidx.core` 1.19. The build failed without them.
- Verified Android builds:
  - The delivery debug APK.
  - The client release APK built with `--obfuscate --split-debug-info`. Without a keystore it came out unsigned, as intended (`apksigner`: no signature).
  - iOS builds weren't run.
- `android:allowBackup="false"` in both apps. This keeps the encrypted secure storage, and the driver's data, out of device backups and restores.
- Cleartext HTTP is allowed in **debug builds only** (`src/debug/AndroidManifest.xml`), for a local backend.
- The fresh-install wipe of `SecureStorage` (iOS keeps the keychain across reinstalls) runs in both apps' `main.dart`.
- App names:
  - Android `strings.xml` in `values` and `values-ar`.
  - iOS `CFBundleDisplayName`, plus `CFBundleLocalizations` set to `ar` and `en`.
  - The delivery app's iOS `NSCameraUsageDescription`.
- Android: `minSdk 24` (Firebase).
- iOS:
  - The deployment target is 15.0.
  - The UIScene manifest is present.
- `.gitignore` covers `**/env/*.json` (except `example.json`), `key.properties`, keystores, `google-services.json` and `GoogleService-Info.plist`.
- `tool/check.sh` now runs the `durra_push` tests too. The last full run was green:
  - `durra_core` 21 tests;
  - `durra_ui` 18;
  - `durra_push` 2;
  - client 12;
  - delivery 29.
- The UI galleries were re-rendered and reviewed: 17 client scenes and 16 driver scenes.
- **Not done yet (needs hardware or accounts):**
  - The motion pass on a real mid-range Android phone in profile mode.
  - Store screenshots (the gallery PNGs are the source).
  - A push test end to end on a device once Firebase exists.
  - The store review accounts; see [REVIEW-ACCOUNTS.md](REVIEW-ACCOUNTS.md).

---

## Packages added

All free and maintained:
- dio, flutter_bloc, equatable, get_it, multiple_result;
- easy_localization, intl, phone_numbers_parser;
- flutter_secure_storage, shared_preferences;
- connectivity_plus, device_info_plus, package_info_plus;
- cached_network_image, skeletonizer, custom_refresh_indicator, lucide_icons_flutter;
- url_launcher, image_picker (driver photo);
- firebase_core, firebase_messaging, flutter_local_notifications.

## Notes for the backend

1. **Governorates:** there is no standalone endpoint. The client reads the governorate list and fees from `GET /checkout`. A `GET /governorates` endpoint would let the address book work before checkout.
2. **Address limit:** the client reads `limit` from `GET /addresses` (it falls back to 10 if the field is missing) and hides "Add" when the book is full. Keep sending `limit`.
3. **FCM tokens:**
   - `firebase_messaging` 17 deprecates `getToken()` / `onTokenRefresh` in favour of Firebase Installation IDs.
   - The push handoff sends to **FCM registration tokens**, so the apps still register those.
   - If the backend moves to the HTTP v1 API with installation IDs, tell the app team. The change is local to `FirebasePushService`.
4. **Driver API on staging:** the driver handoff says it isn't deployed yet. The driver app is built and tested against fixtures that follow the handoff examples, and should be run against staging as soon as it exists.
5. The open questions in BUILD-PLAN §13 (Q1–Q6) are still unanswered. Their defaults are in use.

## CI/CD (after P7)

- **Repository:** public, at `github.com/Al-Durra/al-durra-mobile-apps`.
- **Workflow:** `.github/workflows/ci.yml`.
  - Every PR and push:
    1. `tool/check.sh`, on macOS because the goldens were rendered on Apple silicon.
    2. Then for each app, an Android release APK (obfuscated, versionCode = the run number) and an iOS build without code signing.
  - Each push to `master` replaces the `dev-build` pre-release with both signed APKs.
  - Tags `v*` create a release with the APK, AAB and debug symbols.
- `tool/check.sh` uses `fvm` when it's installed and plain `flutter` otherwise. CI installs the version in `.fvmrc`.
- **Signing:**
  - Each app has its own upload key, kept **outside** the repository in `../al-durra-signing/`. Back that folder up.
  - CI reads the keys from `CLIENT_*` and `DELIVERY_*` Actions secrets.
  - Without the secrets, builds still run but are unsigned and nothing is published.
- **Environment:** builds use `env/example.json` (fixtures) unless a `CLIENT_ENV_JSON` or `DELIVERY_ENV_JSON` secret holds a real environment.
  - Since 2026-12-20 both secrets leave `API_BASE_URL` empty, so test builds ask for the server (see below).
  - To change an environment without a commit: `gh secret set CLIENT_ENV_JSON < file.json` (and `DELIVERY_ENV_JSON`), then `gh workflow run ci.yml --ref master`.

## Server address in test builds (2026-12-20)

- **Why:** until the server has a domain it runs behind free tunnels whose address changes, and each change needed new APKs.
- **What:** `packages/durra_server`, a screen to scan a QR code, paste or type the link, use the demo data, or show the current address as a QR code. Usage is in the root README.
- **When it appears:** on first launch, when the saved server doesn't answer at launch, and from the settings.
- **Checks:** the address must answer `/config` like the Al Durra API before the app switches. That request carries no token.
- **Sign-in:** kept when one server address replaces another, because it's usually the same server behind a new link; a 401 ends it otherwise. So **scan only codes from the team**: the next requests send the sign-in token to that address. Moving to or from demo data signs out.
- **Production:** `APP_ENV=prod` removes the screen and ignores any saved address. Set it, with the real `API_BASE_URL`, for store builds.
- **Permissions:** the customer app now asks for the camera, only when scanning. Before a store release, drop `durra_server` from the app if the store questions that permission.
- **Packages added:** `mobile_scanner` (camera; ML Kit on Android, Vision on iOS) and `qr` (drawing). Both are free.

## Account security, deleted accounts and two-factor login (2026-12-27)

From the backend handoffs `2026-12-26-2030-account-security`, `-2130-deleted-accounts` and `-2300-two-factor-login`. Texts are the website's own (`resources/js/i18n`).

- **Email and phone:** changing the email, or replacing a verified phone, asks for the password. After a wrong password on the phone's last step, the app asks again and sends the same code token. A waiting email has a "Cancel" button.
- **Two-factor login:** the code screen at sign-in, setup (open the authenticator app, QR code, key to copy), recovery codes shown once (copy, share, a warning before leaving), turning it off, and the code when deleting the account.
- **Secrets:** the challenge token, key and recovery codes live in memory only and are kept out of logs and `toString`. Android blocks screenshots on the setup screen (`SecureWindow` and `MainActivity.kt`).
- **Deleted accounts:** new delete text, and ways to reach support when a deleted account signs in. No number of days is mentioned anywhere.
- **Pushes:** the new ids need no code: every `type: account` push reloads the user and opens the account tab.
- **Delivery fees show at checkout only.** The address book's governorate picker has no prices, because delivery may come to depend on the order and not only on the governorate. The checkout total already comes from the server's quote.
- **Still waiting for Firebase (BUILD-PLAN §13 Q2):** Google and Apple sign-in, so also confirming with a new `id_token`, `account.deleted` from `/auth/firebase`, and revoking Apple's token before deleting. Until then, an account without a password is asked to set one first. `IdentityProof.idToken` is ready for it.
- **Package added:** `share_plus` (free), for the recovery codes. `QrCodeView` and `qr` moved from `durra_server` to `durra_ui`.
