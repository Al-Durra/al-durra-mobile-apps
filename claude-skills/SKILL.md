---
name: flutter-new-app
description: Builds a complete new Flutter app (iOS + Android, phone + tablet, portrait + landscape) end to end for a client. Use it whenever the user starts a new Flutter project or app ("new app", "new Flutter project", "start an app for <client>"), hands over a requirements / brand / journey / Figma file for an app, or asks to add splash, brand animations, logo loader, responsive layout, iOS/Android config, security or CI/CD to a Flutter app. It asks the kickoff questions once (app name, bundle ID, brand files, backend, CI/CD, maps key, missing configs), then does every phase itself without stopping: setup, brand theme copied exactly from the client's files, SOLID architecture, animated logo splash, brand loader, skeletons, responsive layouts, platform config, security, performance, CI/CD, features and the done checklist. All techniques are in techs.md next to this file.
---

# Flutter New App — runs the whole build

Everything this skill needs is in **`techs.md`**, in this folder. It is split into numbered parts. Find a part with `grep -n "^# Part" techs.md`, then read only that part (Read with offset/limit).

| Part | Content |
|---|---|
| 1 | Project brief template (`docs/PROJECT-BRIEF.md`) |
| 2 | Brand and theme: the client's files become exact tokens |
| 3 | Architecture: OOP + SOLID |
| 4 | Splash, logo animation, motion, brand loader, pull-to-refresh, icons |
| 5 | Loading UI |
| 6 | Responsive: phone/tablet, portrait/landscape |
| 7 | Android + iOS configuration, Firebase, maps keys |
| 8 | Security |
| 9 | Performance |
| 10 | CI/CD, plus the `ci.yml` and `check.sh` templates |
| 11 | Done checklist |
| 12 | Core technique: stack, folders, network, errors, DI, cubits, l10n, theme, tests, release (§0–§23) |

## How it runs

**The only stop is at the start.** Ask the kickoff questions once. After the answers arrive, do every phase below in order, **without asking for confirmation between phases and without stopping before the last one.**

- Something missing (a key, a file) becomes a clear placeholder, added to *Waiting for* in `docs/PROJECT-BRIEF.md`. Then carry on.
- Ask again only when something blocks the work and has no sensible default.

### Phase 0 — Intake (the only questions)

1. Read every file the user attached or pointed to: requirements, brand guide, logo, fonts, Figma, user journey, API docs, website.
2. Fill the brief from them (Part 1).
3. Ask **in one message** only the items still empty:

**Must have (wait for these):**

1. **App name.** Store name, home-screen name (≤ 12 chars), and the name in each language.
2. **Bundle ID / applicationId** for iOS and Android. Are flavors (dev/staging/prod) needed?
3. **Brand, journey and theme files.** Is there a requirements file, brand guide, logo (SVG), colours, fonts, Figma, user journey, or a reference app or website?
   - If they exist, they are followed **exactly** (Part 2).
   - If none exist, propose a neutral theme and get it approved.
4. **Backend.** API base URL per environment, API docs, auth method. If there is no server yet, use fixtures plus the in-app server screen (Part 10 §5).

**Ask only if relevant:**

5. **CI/CD.** Create it? Repo owner, public or private, what to publish, create signing keys?
6. **Maps.** Are they used? Which provider? If Google: the Android and iOS keys.
7. **Firebase/push.** The `google-services.json` and `GoogleService-Info.plist` files, and the APNs key.
8. **Other keys or configs not attached.** Social login, deep-link domain, OTP/SMS provider, payments (server-side), analytics, support contacts, legal URLs.
9. **Devices and orientations** (default: phone + tablet, all orientations). Min OS (default Android API 24 / iOS 15).
10. **Languages and the default one.** Default when unstated: English first, Arabic second (RTL).
11. **Store accounts.** Apple Team ID, Play Console. These are needed only before a store upload.

Use `AskUserQuestion` for choices and one plain message for free text. **Never ask about stack choices**: Part 12 decides them.

### Phase 1 — Project setup (Parts 1, 10, 12 §1–§2)

- FVM: `fvm use <stable> --force` (never touch the global Flutter).
- `fvm flutter create --org <org> --project-name <name> --platforms=android,ios .`
- Set the final IDs on both platforms.
- `pubspec.yaml` from Part 12 §1, folders from §2, `analysis_options.yaml`.
- Secrets in `.gitignore` from the first commit (Part 8 §1). `env/example.json` with placeholders, and `env/dev.json` locally.
- `tool/check.sh` (Part 10 template). `docs/PROJECT-BRIEF.md` (Part 1).
- `git init` and the first commit.

### Phase 2 — Brand and theme (Part 2, Part 12 §14.5–§14.6)

- `docs/BRAND.md`: a token table where every value cites its source; record conflicts.
- `ColorManager`, `AppColors`, `AppText`, `AppSize`, `AppTheme` for light and dark. Fonts bundled.
- Tests for contrast and for brand tokens.

### Phase 3 — Core architecture (Part 3, Part 12 §3–§13)

- Network (`NetworkService` / `DioService` / interceptors / `ApiConstants` / `AppEnv`).
- `Result`/`Failure`, `BaseRepository`, `BaseStatus`.
- Storage (prefs + secure), logger, JSON helpers, navigation, DI, bootstrap gate, session, settings.
- easy_localization with every language from the first screen.
- SOLID review checklist (Part 3) passes.

### Phase 4 — Logo, splash and motion (Part 4)

- `BrandGeometry` from the client's SVG, then `BrandMarkPainter`, `BrandMark` and `BrandLogo` (Hero).
- `AssemblyTimeline` (or the choreography that fits the logo), `BrandSplash`, and the gate running in parallel with bootstrap.
- `AppMotion`, `Haptics`, `Reveal`, `BrandLoader`, `BrandRefresh`.
- Icon and splash PNGs rendered from the vector. Run `flutter_launcher_icons` and `flutter_native_splash`.
- Timeline, loader and gate tests.

### Phase 5 — Loading and states (Part 5, Part 12 §14.2, §14.8–§14.10)

- Skeleton screens, `ButtonSpinner`, the `BrandLoader` overlay, `EmptyState`, `LoadFailedState`, button locking.

### Phase 6 — Responsive shell (Part 6)

- `Breakpoints` / `ResponsiveContext`, `AppShell` (bottom bar → rail → extended rail plus two panes), capped columns, landscape-phone rules.
- The gallery test across the 7 sizes, in every language and both themes.

### Phase 7 — Platform configuration (Part 7)

- **Android:** Gradle (signing from `key.properties`, maps placeholder, desugaring if needed), manifest (backup off, data extraction rules, locale config, predictive back, queries), cleartext in debug only, localised `app_name`.
- **iOS:** Info.plist keys (display name per language, `CFBundleLocalizations`, scene manifest, orientations, usage strings, encryption flag), AppDelegate, deployment target, capabilities, privacy manifest, `Secrets.xcconfig`.
- Firebase and maps wiring only if Phase 0 says they are used.

### Phase 8 — Security and performance passes (Parts 8, 9)

- Install marker plus a secure-storage wipe, 401 → full sign-out, log redaction, deep-link/QR/WebView rules, screenshot protection where the brief needs it.
- Startup work runs in parallel, `RepaintBoundary` on animations, lazy lists, `cacheWidth`, isolates for heavy JSON.

### Phase 9 — CI/CD (Part 10), if requested in Phase 0

- `.github/workflows/ci.yml` from the template.
- `gh repo create` with the owner and visibility given.
- Signing keys outside the repo (`../<app>-signing/`) plus `gh secret set`, and the env secret.
- Push, watch the run (`gh run watch`), fix it until it's green. Confirm the dev build is published.

### Phase 10 — Features (Part 12 §17 checklist)

- Build the screens in the order of the user journey or requirements. For each one: model → repository (interface + implementation) → cubit → screen, plus translations and tests.
- Every screen follows Parts 2, 4, 5 and 6.

### Phase 11 — Done gate (Part 11)

- `bash tool/check.sh` is green, the gallery is rendered and reviewed, and a release build has been launched on an emulator or device.
- Go through the Part 11 checklist, plus the Part 8 §9 and Part 9 checklists.
- Commit.

### Final report to the user

- What was built.
- Where the secrets live (never their values).
- What is in *Waiting for*.
- How to run and install the app.
- Any checklist item that was skipped, and why.

## Rules that always hold

- **Brand fidelity:** exact hex values, fonts, logo geometry, icons, radii and copy from the client's files. Never redraw or "improve" them. A colour that fails contrast gets a *derived* token, and the brand value is not touched.
- **Every screen** works on phone and tablet, in portrait and landscape, in light and dark, in every language (RTL), at text scale 1.3, and with reduced motion.
- **Engineering:** SOLID and OOP (Part 3), secure by default (Part 8), within the performance budgets (Part 9).
- **Free packages and services only.** FVM per project. Secrets never in git.
- **Git:** commit locally after each phase. Push only to the repo the user asked for in Phase 0.
- **Project rules win:** if the project has its own `CLAUDE.md` or technique, follow it and mention the difference once.
- **Partial use:** for an existing app ("add a branded splash", "make it work on tablets", "set up CI"), run only the matching phase and its parts.

## Existing project mode

Use this when the skill runs inside a project that already has `pubspec.yaml` and `lib/`.

1. **Audit, don't recreate.**
   - Read `pubspec.yaml`, `lib/`, `android/`, `ios/`, `.github/`, the README and any `CLAUDE.md`, plus the brand files the user gives.
   - For each phase 1–9 and 11, record whether it is **done**, **partial** or **missing**, with file evidence, in `docs/UPGRADE-PLAN.md`.
2. **Ask once** for only the Phase 0 items still unknown (usually brand files, keys and CI/CD), together with the audit summary.
3. **Fix every gap, phase by phase, without stopping.** Keep the app's working features and its data and API contracts.
   - If the app's existing architecture differs from Part 12, keep it where changing it would mean a rewrite. Bring new code to the standard, and list the old differences in the report.
   - Never change the bundle ID or the signing key of an app that's already published.
4. Run the Phase 11 gate, then report: before and after per phase, and what's left.
