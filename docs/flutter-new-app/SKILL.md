---
name: flutter-new-app
description: Kickoff and build playbook for a NEW Flutter mobile app (phone + tablet, iOS + Android) for a client. Use it whenever the user starts a new Flutter project or app, says "new app", "new Flutter project", "start an app for <client>", hands over a requirements / brand / journey / Figma file for an app, or asks to set up splash, brand animations, logo loader, responsive layout, iOS/Android config or CI/CD for a fresh Flutter app. It first collects the project inputs (app name, bundle ID, brand files, CI/CD, maps key, Firebase and other configs), then builds on the flutter-app-technique stack with the brand taken exactly from the client's files, an animated logo splash, brand loader and skeletons, responsive phone/tablet portrait/landscape layouts, hardened iOS/Android configs, SOLID architecture, performance and security rules.
---

# Flutter New App — kickoff and build playbook

This skill sets up a new client app. It **adds to** the `flutter-app-technique` skill and never contradicts it:

- **Technique:** state, network, errors, DI, folders, l10n, theme mechanics, tests.
- **This skill:** project intake, brand fidelity, splash and motion, loading, responsive layout, platform config, security, performance and CI/CD.

Load `flutter-app-technique` too, and read its whole file for a new project.

## When this skill runs

- At the **start** of any new Flutter app: before `flutter create`, before any code.
- When a new client brief, brand book, journey map or Figma link arrives for an app.
- Partially, when an existing app needs one of the parts below. Load only that reference.

## Step 1 — Read what is attached, then ask only what is missing

1. Read every file the user attached or pointed to: requirements, brand guidelines, journey/flows, Figma, logo files, fonts, API docs, an existing website.
2. Fill `templates/PROJECT-BRIEF.md` from them.
3. Then ask, **in one message**, only the items still empty.

Never ask about anything the technique decides (stack, state management, folders, loaders, etc.). The questions are about **this project's inputs**.

### Must-ask (no code is written without these)

| # | Question | Why / default offered |
|---|---|---|
| 1 | **App name.** Store name, home-screen name (≤ 12 chars), and the name in each language. | Labels, `CFBundleDisplayName`, Android `app_name` per locale. |
| 2 | **Bundle ID / applicationId.** iOS and Android (same or different?). Are flavors needed (dev/staging/prod suffixes)? | It can never change after the first store upload. Offer `com.<company>.<app>` as a suggestion only. |
| 3 | **Brand, journey and design files.** Is there a requirements file, brand guideline, logo (SVG/AI/PDF), colour palette, fonts, Figma/XD link, user journey or flow, reference app or website? | **If they exist they are the law.** Colours, type, logo, spacing, radii, icons, copy and flows are matched exactly (`references/brand-and-theme.md`). If nothing exists, say so and propose a neutral theme for approval. |
| 4 | **Backend.** API base URL per environment, API docs/handoff, auth method (OTP, password, social), and whether a staging server exists. | `env/<env>.json`. Without a server: fixtures and the test-build server screen (`references/ci-cd.md` §5). |

### Ask when relevant (the brief or features show it is needed)

| # | Question | Notes |
|---|---|---|
| 5 | **CI/CD.** Create it? Repo owner (user or org), public or private, what to publish (dev APK on each push, tagged releases, TestFlight, Play internal track)? Create new signing keys or use provided ones? | `references/ci-cd.md`. Public repo means extra secret hygiene. |
| 6 | **Maps.** Are maps, places, routing or live tracking used? Which provider? If Google Maps: **Android and iOS API keys** (or permission to create them), and the restriction settings. | Free route: `flutter_map` + OSM tiles. Google Maps mobile SDK map loads are free but need a billing account; Places/Directions cost money. See `references/platform-config.md` §4. |
| 7 | **Push/Firebase.** Firebase project? `google-services.json`, `GoogleService-Info.plist`, APNs key (.p8) or Apple account access? | Files never go in git. CI gets them from secrets. |
| 8 | **Other keys and configs not yet attached.** Payment gateway (server-side only), social login client IDs (Google/Apple), deep-link domain (assetlinks / AASA), OTP/SMS provider, analytics/crash reporting, support phone/WhatsApp/email, terms and privacy URLs. | List exactly which ones are missing. Placeholders go in `env/example.json`. |
| 9 | **Devices and platforms.** Phone + tablet, all orientations (default: yes, all). Min OS (default Android 7.0 / API 24, iOS 15). Web or desktop too? | Locking orientation needs a brand or requirement reason. |
| 10 | **Languages.** Which ones, and which is the default? | Technique default: EN default + AR (RTL). Use the requirements file if it says otherwise. |
| 11 | **Store and accounts.** Apple Team ID, App Store Connect / Play Console access, store listing owner. | Only needed before the first store upload. Dev builds don't need it. |

Use `AskUserQuestion` for choice-type items (CI target, maps provider, orientations) and one plain message for free-text items (name, bundle ID, URLs).

**Don't stall.** Once 1–4 are answered, start building. Missing keys become clearly marked placeholders, listed in `docs/PROJECT-BRIEF.md` under *Waiting for*.

## Step 2 — Build in this order

1. **Toolchain and skeleton.** FVM pin, `flutter create --org <reverse-domain> --platforms=android,ios`, set the bundle IDs, technique §1–§2 folders, `.gitignore` secrets from commit #1, `tool/check.sh` (`templates/check.sh`).
2. **Brand tokens.** Read `references/brand-and-theme.md`. Write `docs/BRAND.md` (a table mapping every brand value to its token), then `ColorManager` / `AppColors` / `AppText` / `AppSize` / `AppTheme`, fonts and the logo as vector. Add the contrast test.
3. **Architecture core.** Read `references/architecture-solid.md` and technique §3–§13: network, Result/Failure, repositories, cubits, DI, bootstrap gate, session.
4. **Brand motion.** Read `references/splash-logo-motion.md`: native splash, then the animated logo splash, AppMotion, Haptics, Reveal, brand loader and pull-to-refresh, icon and splash assets rendered from the vector.
5. **Loading.** Read `references/loading.md`: skeletons, button spinners, full-screen brand loader, empty versus failed.
6. **Responsive shell.** Read `references/responsive.md`: breakpoints, adaptive navigation, capped columns, landscape phone, tablet two-pane.
7. **Platform config.** Read `references/platform-config.md`: Android and iOS manifests/plists, permissions, signing, icons, splash, maps keys, Firebase files, privacy manifest.
8. **Security and performance passes.** Read `references/security.md` and `references/performance.md`. Their checklists run before every release.
9. **CI/CD.** Read `references/ci-cd.md`, using `templates/ci.yml`, the signing secrets and dev-build publishing.
10. **Features.** Follow the technique's feature checklist (§17), screen by screen, following the journey file.
11. **Done gate.** Run `references/done-checklist.md`.

## Non-negotiables

- **Brand fidelity.** Hex values, fonts, logo geometry, icon style, radii, spacing and copy come from the client's files exactly. They are never "improved", re-tinted or redrawn. If a brand colour fails contrast, add a *derived* foreground token and note it in `docs/BRAND.md`; the brand value stays untouched.
- **The logo is vector**, from the client's SVG or exported paths. The splash's last frame, the app bar logo, the launcher icon and the native splash are the same drawing.
- **Every screen** works on phone and tablet in portrait and landscape, in light and dark, in every language (RTL included), at text scale 1.3, and with reduced motion.
- **SOLID and OOP:** depend on interfaces, keep one reason to change per class, build with composition and immutable values (`references/architecture-solid.md`).
- **Security:** no secret in the repo or the binary, tokens in SecureStorage only, HTTPS in release, minimal permissions, PII cleared on sign-out and on 401 (`references/security.md`).
- **Performance:** 60/120 fps on a mid-range Android; animations are transform/opacity only, inside a `RepaintBoundary`; lists are lazy; images are decoded at display size (`references/performance.md`).
- **Free only. FVM per project. Never touch the global Flutter.**
- **Before saying done:** run `bash tool/check.sh` (format, l10n parity, analyze, tests) and the gallery screenshots, and launch a release build on a device or emulator.

## Files in this skill

| File | Read when |
|---|---|
| `templates/PROJECT-BRIEF.md` | Kickoff. Copy it to `docs/PROJECT-BRIEF.md` in the new repo and keep it current. |
| `references/brand-and-theme.md` | Turning brand files into tokens and a theme. |
| `references/architecture-solid.md` | OOP/SOLID applied to the technique's layers, with examples. |
| `references/splash-logo-motion.md` | Native splash, the logo-assembly splash, the motion system, brand loader, pull-to-refresh, generated icons. |
| `references/loading.md` | Which loading UI to use where. |
| `references/responsive.md` | Phones, tablets, both orientations, foldables, the test matrix. |
| `references/platform-config.md` | Android and iOS project settings, permissions, keys, signing. |
| `references/security.md` | Threats and the controls for each. |
| `references/performance.md` | Startup, frame time, memory, size. |
| `references/ci-cd.md` | GitHub Actions, signing secrets, dev builds, releases, the test-build server screen. |
| `references/done-checklist.md` | Before every handover or release. |
| `templates/ci.yml`, `templates/check.sh` | Copy them, then rename the placeholders. |

These patterns come from shipped apps (Al Durra client + driver, 2026-12): a pub workspace with a shared `*_core` / `*_ui` package when there are two or more apps, and a single app otherwise.
