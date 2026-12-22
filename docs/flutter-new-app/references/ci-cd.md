# CI/CD: GitHub Actions, signing, dev builds, releases

Free route: **GitHub Actions** (free minutes on public repos; private repos have a monthly quota, and macOS minutes count 10×) plus **GitHub Releases** for APK distribution. Firebase App Distribution, TestFlight and the Play internal track are also free.

## 1. Repository

Ask at kickoff: owner (user or org), name, public or private.

```bash
gh repo create <owner>/<repo> --private --source . --remote origin   # or --public
git push -u origin main
```

- Public repo: turn on secret scanning and push protection. Re-read security.md §1 before the first push.
- Branch protection on `main`: require the `check` job.

## 2. The pipeline (`templates/ci.yml`)

```
PR / push        → check  (tool/check.sh: format, l10n parity, analyze, all tests)
                 → android (release APK, obfuscated, signed if secrets exist, versionCode = run number)
                 → ios     (release compile, --no-codesign)
push to main
 or manual run   → publish: rolling "dev-build" pre-release with the APK(s)
tag vX.Y.Z       → GitHub Release vX.Y.Z: APK + AAB (+ symbols as a private artifact)
```

- **`check` runs on macOS** if goldens were rendered on Apple silicon (Linux rasterises paths differently). Otherwise `ubuntu-latest` is cheaper.
- **Flutter version:** `subosito/flutter-action` with `flutter-version-file: .fvmrc`, the same version as FVM locally.
- **Build number:** `--build-number=${{ github.run_number }}` makes each build install over the previous one.
- Without secrets, builds still run, using `env/example.json` (fixtures) and producing unsigned artifacts. Nothing is published.
- `concurrency` cancels superseded PR runs.

## 3. Secrets

Set them in Settings → Secrets and variables → Actions, or with `gh secret set`:

| Secret | Content |
|---|---|
| `APP_ENV_JSON` | Contents of `env/<env>.json` for the build |
| `ANDROID_KEYSTORE_BASE64` | `base64 -i upload.jks` |
| `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | |
| `GOOGLE_SERVICES_JSON_BASE64` / `GOOGLE_SERVICE_INFO_PLIST_BASE64` | With Firebase |
| `MAPS_API_KEY_ANDROID` / `MAPS_API_KEY_IOS` | With Google Maps |

Monorepo with several apps: prefix every name per app (`CLIENT_…`, `DRIVER_…`) and use a matrix with `secrets[format('{0}_ENV_JSON', matrix.prefix)]`.

### Creating Android signing keys (when asked to)

```bash
mkdir -p ../<app>-signing && cd ../<app>-signing        # outside the repo
keytool -genkeypair -v -keystore upload.jks -keyalg RSA -keysize 4096 -validity 10000 \
  -alias upload -dname "CN=<App>, O=<Company>, C=<CC>"
# passwords: generate (openssl rand -base64 24), store in the team password manager + README in that folder
gh secret set ANDROID_KEYSTORE_BASE64 < <(base64 -i upload.jks)
gh secret set ANDROID_KEYSTORE_PASSWORD --body "<pw>"
gh secret set ANDROID_KEY_ALIAS --body upload
gh secret set ANDROID_KEY_PASSWORD --body "<pw>"
keytool -list -v -keystore upload.jks -alias upload | grep SHA1   # → Maps/Firebase key restrictions
```

Tell the user where the keystore is and that losing it means losing updates, unless Play App Signing is enabled (enable it at the first Play upload).

## 4. Optional: store tracks (free)

- **Play internal track:** a service-account JSON from Play Console (API access) goes into the secret `PLAY_SERVICE_ACCOUNT_JSON`. A tag job uploads the AAB with `r0adkll/upload-google-play` (track `internal`). The first upload must be made by hand in the console.
- **TestFlight:** an App Store Connect API key (.p8, key ID, issuer ID) goes into secrets. Then, on `macos-latest`: `flutter build ipa --export-options-plist=ios/ExportOptions.plist`, and upload with `xcrun altool --upload-app` or fastlane `pilot` (free). Signing uses automatic provisioning through the API key (`-allowProvisioningUpdates`). This needs an Apple Developer account, which is paid by the client, not a tool cost.
- **Firebase App Distribution** for testers without stores uses `wzieba/Firebase-Distribution-Github-Action` with a service account.

## 5. Test builds without a fixed server: the in-app server screen

When the backend has no stable domain yet (local machine, free tunnels whose URL changes):

- Build test APKs with `API_BASE_URL: ""` in `APP_ENV_JSON`. A release build with no URL opens a **Server** screen on first launch.
- **The screen:** paste a link or **scan a QR** (`mobile_scanner`, free), then *Connect*.
  - `ServerAddress.normalize`:
    - Extracts the URL from any text.
    - Uses `https` for public hosts and `http` for local ones (localhost, `.local`, private IPs).
    - Keeps a sub-folder and appends `/api/v1`.
  - `checkServer` calls the public config endpoint **without a token**. It accepts the server only if the response has the app's expected shape, and maps 5xx or no connection to "unreachable".
- **Demo data** button (fixtures). It shows the current server and offers "Show as QR" (`qr` package) so another tester can scan it.
- Switching servers keeps the sign-in between real servers and drops it to or from demo. It resets config, cart and other per-server state, then re-registers `NetworkService` in DI.
- The screen is **hidden when `APP_ENV=prod`**, and production builds always use the compiled URL.
- Android needs a camera permission (`NSCameraUsageDescription` on iOS). The scan screen pauses the camera with the app lifecycle.
- Security: tell testers to scan only codes from the team. The token never goes to a host the user just entered until they sign in there.

Put this in a shared `*_server` package when there are several apps. To update the URL for everyone, change the `APP_ENV_JSON` secret, then run the workflow by hand (`workflow_dispatch`).

## 6. Local gate = CI gate

`tool/check.sh` (`templates/check.sh`) is the same script CI runs. It uses `fvm` when present and plain `flutter` on CI. Nothing is "done" until it passes locally.
