# Al Durra mobile apps

[![CI/CD](https://github.com/Al-Durra/al-durra-mobile-apps/actions/workflows/ci.yml/badge.svg)](https://github.com/Al-Durra/al-durra-mobile-apps/actions/workflows/ci.yml)

Flutter apps for Al Durra Electronics. Both use the website's theme, with Arabic as the default language and English available.

| App | Folder | For |
|---|---|---|
| Al Durra | [apps/client](apps/client) | Customers: the whole store, cart, checkout, orders and account. |
| Durra Driver | [apps/delivery](apps/delivery) | Al Durra's delivery drivers: assigned orders, delivery steps, cash. |

Shared code lives in [packages/](packages):
- `durra_core`: API, errors and storage.
- `durra_ui`: theme, components and brand animations.
- `durra_push`: notifications.
- `durra_server`: the server address screen of test builds (link or QR code).

## Start

Flutter is pinned with [FVM](https://fvm.app) (`.fvmrc`).

```sh
fvm install
cd apps/client && cp env/example.json env/dev.json && fvm flutter run --dart-define-from-file=env/dev.json
```

`env/example.json` runs on built-in test data, so no backend is needed. Each app's README has its demo account.

## Builds

[GitHub Actions](.github/workflows/ci.yml) runs on every pull request and every push:

1. **Check:** formatting, Arabic/English key parity, `flutter analyze`, then every test (`tool/check.sh`).
2. **Builds:** an Android release APK and an iOS compile for each app.
3. **Publishing:**
   - Each push to `master` updates the **[dev-build](https://github.com/Al-Durra/al-durra-mobile-apps/releases/tag/dev-build)** pre-release with signed APKs of both apps.
   - Tag `vX.Y.Z` to create a release with the APK and the Play bundle (AAB).

## Connecting a test build to a server

The server's address changes often, so it isn't built into the app. A test build asks for it the first time it opens, and again at launch if the saved server no longer answers.

- **Scan:** any QR code that contains the server's link works.
- **Paste or type:** `https://name.trycloudflare.com` is enough; the app adds `/api/v1`.
- **Share:** once one phone is connected, *Server → Show as QR code* lets the next phone scan it.
- **Change it later:** *Account → Server* in the customer app; *Profile → Server* or the sign-in screen in the driver app.

Use an `https` link: the downloadable APKs refuse plain `http`. Builds with `APP_ENV=prod` have no such screen and always use `API_BASE_URL`.

Docs:
- [docs/BUILD-PLAN.md](docs/BUILD-PLAN.md): the plan.
- [docs/LOG.md](docs/LOG.md): what was built.
- [docs/FLUTTER-APP-TECHNIQUE.md](docs/FLUTTER-APP-TECHNIQUE.md): coding conventions.
- [claude-skills/](claude-skills/SKILL.md): Claude Code skill + commands for any Flutter app. Install with `bash claude-skills/install.sh`, then use `/flutter-new` (new app end to end), `/flutter-upgrade` (bring the current project to the standard), or one part: `/flutter-brand`, `/flutter-splash`, `/flutter-loading`, `/flutter-responsive`, `/flutter-platform`, `/flutter-security`, `/flutter-performance`, `/flutter-cicd`, `/flutter-feature`, `/flutter-check`. `techs.md` holds all the techniques.
