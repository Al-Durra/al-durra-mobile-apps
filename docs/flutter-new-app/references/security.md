# Security: threats and controls

This extends technique §21–§22. Assume a hostile device, network and reader of the binary. The server is the only trusted party: **the app never holds a secret the server could be harmed by.**

## 1. Secrets and the repository

| Item | Where it lives | Never |
|---|---|---|
| `env/<env>.json` (base URL, public IDs) | git-ignored. CI writes it from `<APP>_ENV_JSON` | Committed. `env/example.json` holds placeholders only |
| Android keystore + `key.properties` | `../<app>-signing/` outside the repo, plus CI secrets (base64) | In the repo, or in the cloud without a password manager copy |
| Maps / Firebase / social client IDs | `local.properties`, `Secrets.xcconfig`, CI secrets, then **restricted** by package/bundle/SHA | Unrestricted keys |
| Payment, admin, SMS, third-party server keys | **Backend only** | In the app, even as a `--dart-define` (the binary is readable) |
| Webhooks (Slack, etc.) | Backend `.env` | In any client or public repo |

- `.gitignore` covers these from commit #1: `**/env/*.json`, `!**/env/example.json`, `key.properties`, `*.jks`, `*.keystore`, `*.p8`, `*.p12`, `.env`, `google-services.json`, `GoogleService-Info.plist`, `Secrets.xcconfig`.
- A public repo also has secret scanning plus push protection turned on.
- A leaked key gets **rotated**, not deleted from history. History is forever.

## 2. Session and tokens

- Tokens live in `SecureStorage` only:
  - Android: Keystore-backed.
  - iOS: Keychain with `first_unlock_this_device`.
- Tokens never go in prefs, logs, URLs, analytics or crash reports.
- **On a fresh install, wipe the secure storage** (an install marker in prefs), because the iOS Keychain survives deletion.
- **401 → sign out everywhere:** clear the token, in-memory PII, caches with user data and the push token registration, then route to sign-in. **One** refresh attempt at most, and concurrent 401s share it (a lock).
- Sign-out also tells the server (revokes the token), and it is the same code path as a 401.
- Sensitive screens (payment, profile edit, delete account) re-confirm with `local_auth` (biometric or device PIN, free) when the brief asks for it.

## 3. Network

- **HTTPS in release.** Cleartext only in the debug manifest or a Debug ATS exception, for the dev host only.
- Dio: `connectTimeout` / `receiveTimeout` set, and `followRedirects` only within the same host.
  - **Never log bodies or headers in release** (`MyLogger` is a no-op; `redact()` covers `Authorization`, `password`, `otp`, `token`).
- **Certificate pinning** is optional. It's worth it for banking, payments or high-risk apps:
  - Pin the **SPKI hash of the intermediate or the backup key**, never the leaf. Ship two pins, and include a kill switch (remote config).
  - Without a rotation plan, pinning bricks the app on the next certificate renewal. Note this trade-off in the brief.
- Send a client identity header (`X-Client: android|ios`, app version). The server enforces `minVersion` → forced update screen (technique).
- The server does rate limiting, OTP attempts and lockouts. The app only shows them.

## 4. Data at rest and in memory

- Classify data in the brief: public, user, sensitive (payment, IDs, location history, other people's data).
- **Other people's PII** (for example a driver seeing a customer's phone and address) lives **in memory only**:
  - It is never cached, logged or put in notifications' persistent payloads.
  - It is cleared on sign-out, on 401 and when the order closes.
- Caches hold only what offline use needs, and they are cleared on sign-out.
- Android: backups and device transfer are off (`dataExtractionRules`, platform-config.md).
- **Screenshots and app-switcher previews** of sensitive screens: use `FLAG_SECURE` on Android and a blur/cover view on iOS, through a small platform channel or `screen_protector` (free). Turn it on per screen and off on dispose, not app-wide, unless the brief asks.
- The clipboard never receives tokens or OTPs. If a code must be copied, clear it after 60 s.

## 5. Input and output

- Validate everything at the edge with value objects (`PhoneNumber.parse`, `Email`, `Money`), and validate again on the server.
- **Deep links and push payloads are untrusted input:**
  - Parse them into a typed route, using an allowlist of paths.
  - Load objects by ID through the API, which checks ownership.
  - Never navigate to a raw URL from a payload. Never auto-act (pay, delete) from a link.
- **Scanned QR codes and pasted URLs:**
  - Normalise them.
  - Show the destination host before acting.
  - Accept only expected schemes and hosts.
  - Never send the session token to a host the user just typed.
- **WebView** only for the app's own domain:
  - JavaScript only if needed.
  - Block navigation outside an allowlist (`NavigationDelegate`), open external links in the browser, and provide no JS bridge that can reach tokens.
- `url_launcher`: the app builds `tel:`, `mailto:` and `https:` URIs itself, and never passes user strings unchecked.
- Render server text as text. HTML is rendered only through a sanitising widget with an allowlist.

## 6. Binary and platform hardening

- Release builds use `--obfuscate --split-debug-info=build/symbols/<version>`. Keep the symbols privately (they're a CI artifact, not in a public release).
- Release builds are never debuggable. `android:exported="false"` is set on every component except the launcher activity and intentional deep-link entries.
- For money buttons, set `filterTouchesWhenObscured` (Android tapjacking) on the activity through a theme or platform channel, when the brief is high-risk.
- Root/jailbreak and emulator detection are advisory only (they are bypassable). Use them for high-risk apps to warn or limit, never as the only control. Play Integrity / App Attest through Firebase App Check is the stronger free signal.
- Permissions: the minimal set, asked in context, with a rationale. Denial is handled ("permanently denied" leads to an Open Settings button), and features degrade gracefully.

## 7. Supply chain

- Pin dependency majors. Commit `pubspec.lock` for apps. Prefer verified publishers and packages that are maintained (an update within 12 months, real issue activity).
- Run `fvm dart pub outdated` monthly. Run `osv-scanner --lockfile=pubspec.lock` (free) in CI, or scan by hand before release.
- GitHub Actions:
  - Pin actions to major tags from verified creators.
  - `permissions: contents: read` by default. Only the publish job gets `contents: write`.
  - No secrets in `pull_request` jobs from forks (GitHub withholds them, so don't work around it).
- Never `curl | bash` in CI.

## 8. Privacy and compliance

- Privacy manifest, App Store labels and Play Data safety all match what the code actually collects.
- Account deletion is in-app (store requirement) and is carried out on the server.
- Analytics and crash reports carry no PII: a user ID hash at most, and opt-out where the law requires it.
- Location, camera and contacts are collected only while the feature is in use, and are never uploaded silently.

## 9. Release security checklist

- [ ] `git log -p | grep -iE "api[_-]?key|secret|password|BEGIN (RSA|EC|PRIVATE)"` → nothing real.
- [ ] Release APK/IPA: `strings` on it shows no backend secrets, and only the restricted public IDs.
- [ ] Release refuses http (try an http base URL and see the clear error).
- [ ] Sign out, then kill and relaunch the app → no user data visible, and secure storage is empty.
- [ ] A 401 mid-session lands on sign-in, and in-memory PII is gone.
- [ ] A deep link to another user's object → not-found or forbidden screen, no data.
- [ ] Logs from a release build (`adb logcat`, Console.app) contain no tokens, PII or request bodies.
- [ ] Permissions list in the built manifest/plist = the brief's list.
