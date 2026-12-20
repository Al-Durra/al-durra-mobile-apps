# Al Durra: driver app (`durra_delivery`)

The app for Al Durra's own delivery drivers:
- the assigned orders;
- swipe steps (picked up, out for delivery, delivered, or couldn't deliver);
- proof-of-delivery photos;
- cash held and settlements;
- history.

Arabic is the default language; English is also available.

The plan is in [../../docs/BUILD-PLAN.md](../../docs/BUILD-PLAN.md) §8, and the progress log is in [../../docs/LOG.md](../../docs/LOG.md) §P5.

## Run

```sh
cp env/example.json env/dev.json        # env/*.json is git-ignored, except example.json
fvm flutter run --dart-define-from-file=env/dev.json
```

| Key | Meaning |
|---|---|
| `API_BASE_URL` | `fixtures` runs on the built-in driver API (seven seeded orders, history, cash). Otherwise, the API root **including** `/api/v1`. Empty: a release build asks on first launch, a debug build uses `fixtures`. An address picked on the Server screen wins over this one, except when `APP_ENV` is `prod`. |
| `FIREBASE_ENABLED` | `false` turns push off. `true` needs the Firebase files (see the client README; same steps). |

**Fixtures demo driver:** `01112345678` / `password`. Five wrong passwords trigger the throttle error.

## Privacy rule (do not break)

Customer names, phones and addresses are kept **in memory only**:
- They are never written to `CacheStorage` or `SecureStorage`, and never logged.
- They are cleared on sign-out and on any 401.
- `test/driver_flow_test.dart` checks this. Keep that test passing when adding features.

## Push

| `data.event` | What the app does |
|---|---|
| `assigned` | Reloads the list and shows a top card. |
| `unassigned` | Removes the order. |
| `cancelled` | Shows a blocking alert on the `driver_urgent` (high importance) channel. |

A tap opens the order. If it's gone, the list opens instead.

## Checks and release

These are the same as the client app (see [../client/README.md](../client/README.md)), using this folder:

```sh
bash tool/check.sh                                           # from the repository root
cd apps/delivery && UI_GALLERY_OUT=build/gallery fvm flutter test test/tool/ui_gallery_test.dart
fvm flutter build appbundle --release --dart-define-from-file=env/prod.json \
  --obfuscate --split-debug-info=build/symbols/android
```

The release needs `android/key.properties` with this app's own upload key. iOS asks for camera permission (the delivery photo) with the text in `Info.plist`.
