# Project brief — <App name>

> Filled at kickoff from the client's files and answers. Update this file whenever an input arrives.
> Secrets are **never** written here. This file records only *where* each secret lives.

## Identity

| Item | Value |
|---|---|
| Store name (EN / AR / …) | |
| Home-screen name (≤ 12 chars) | |
| iOS bundle ID | |
| Android applicationId | |
| Flavors | none / dev · staging · prod (suffixes: `.dev`, `.stg`) |
| Org / company (reverse domain) | |
| Version scheme | `1.0.0+<CI run number>` |

## Brand sources (the law)

| Source | Location | Notes |
|---|---|---|
| Requirements / SRS | | |
| Brand guideline | | |
| Logo (vector) | | SVG / AI / PDF. A PNG is not enough: ask for the vector. |
| Fonts + licence | | |
| Figma / XD | | Pages and frames used as reference |
| User journey / flows | | |
| Reference app / website | | |

Missing brand sources: <list>. If none exist, record "neutral theme approved on <date>".

## Platforms and devices

- Phone + tablet, portrait + landscape: yes / exceptions:
- Min OS: Android API __ · iOS __
- Extra targets (web / macOS / Windows):
- Languages (default first):

## Backend and environments

| Env | API base URL | Notes |
|---|---|---|
| dev | | fixtures if empty |
| staging | | |
| prod | | |

Auth method: ______ · API docs: ______

## Integrations

| Integration | Needed? | Status | Where the key lives |
|---|---|---|---|
| Maps (provider) | | | `local.properties` / `Secrets.xcconfig` / CI secret |
| Firebase (push, crash) | | | `google-services.json`, `GoogleService-Info.plist` → CI secrets |
| APNs key | | | Apple account → Firebase |
| Social login | | | |
| Payments (server-side) | | | backend only |
| Deep links domain | | | `assetlinks.json` / `apple-app-site-association` |
| Analytics | | | |
| Support contacts / legal URLs | | | `env` / remote config |

## CI/CD

- Repo: `<owner>/<repo>` · visibility: public / private
- Publish: dev APK on push to main · release on tag `v*` · TestFlight · Play internal
- Android signing: new keys in `../<app>-signing/` + GitHub secrets / provided by client
- iOS signing: automatic, Team ID ______

## Waiting for

- [ ] <item> — asked on <date>

## Decisions log

| Date | Decision | Why |
|---|---|---|
