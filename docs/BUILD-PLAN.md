# Al Durra mobile apps: build plan and master prompt

> **For:** the engineer or coding agent who builds both Flutter apps.
> **Builds:** two apps in one repository:
> - `apps/client`, the customer shopping app. It does everything the website does.
> - `apps/delivery`, the app for the store's own drivers.
>
> **Date:** 2026-12-18. **Status:** not started.
>
> Read this whole file before writing code. Then work through the phases in section 12, in order. Each phase ends only when its done-checklist passes.

---

## 0. The brief, in one paragraph

Build two native-quality Flutter apps for **Al Durra Electronics** (الدرة للإلكترونيات), an Egyptian electronics store.

- **The client app** is the website in an app. It has the same catalogue, cart, wishlist, sign-in, checkout, orders, reviews, account and store pages, and the same accounts and data.
- **The delivery app** is for the store's drivers. They pick up packages, deliver them, record failed tries and see the cash they hold.

**The look.** Both apps use the website's design tokens exactly: charcoal, pearl and gold, with Alexandria and IBM Plex fonts. Neither app invents a new palette.

**The feel.** On top of that sits a modern motion layer, owned by the brand, and it should impress:
- The logo builds itself out of its five gold facets.
- Pull-to-refresh assembles the logo as you pull.
- A placed order is packed into a sealed Durra box and driven away by a van.
- A driver swipes a scooter along a track to confirm each step, and a delivery ends with a short celebration.

Every animation is smooth on a mid-range Android phone, can be skipped where it's long, and turns into its end state under the system's reduced-motion setting.

---

## 1. Sources of truth, in order of precedence

When two sources disagree, the higher one wins. Never guess an API shape: read it.

| # | Source | Path | Use it for |
|---|---|---|---|
| 1 | **Backend handoffs**, the newest file winning | `../al-durra-store-backend/docs/handoffs/*.md` | Every endpoint, field, error code and push format. Today: `2026-12-16-1856-customer-api.md`, `2026-12-16-1908-driver-api.md`, `2026-12-16-1912-push.md`, `2026-12-18-0357-api-fixes.md`. |
| 2 | **Backend code** (Laravel 13) | `../al-durra-store-backend/` (`routes/api.php`, `app/Http/Controllers/Api/V1/`, `app/Http/Resources/`, `app/Enums/`) | Exact JSON field names, enums and resources the handoffs don't spell out. |
| 3 | **This plan** | `docs/BUILD-PLAN.md` | Product, UX, motion and structure decisions. |
| 4 | **Flutter technique v2.0** | `docs/FLUTTER-APP-TECHNIQUE.md` | Architecture, code conventions, tests, release. Apply it without asking. Section 2 lists where this project differs. |
| 5 | **The website** (the live storefront: Inertia + React) | `../al-durra-store-backend/resources/js/` and `resources/css/app.css` | The look: tokens, components, copy (`i18n/{ar,en}.json`), page content and order, formatting (`lib/format.ts`). |
| 6 | Backend planning context | `../al-durra-store-backend/docs/APPS-PLAN.md` | Why things are the way they are (accounts, drivers, cash, privacy). |

**Before every phase,** pull the backend and read any handoff you haven't read yet:

```bash
git -C ../al-durra-store-backend pull
```

A newer handoff overrides an older one. For example, `2026-12-18-0357-api-fixes.md` removed the newsletter.

**Questions to the backend developer** go in a new file in `../al-durra-store-backend/docs/handoffs/`, named `YYYY-MM-DD-HHMM-<topic>.md` (Cairo time). That folder is how the two sides talk.

**Not a source:** the old mock demo in `../al-durra-store-demo/apps` and `packages/shared_design_system`. Its colours are wrong (destructive `#E40014` instead of `#B42318`, pill-shaped buttons, background `#F9FAF9`) and it is mostly empty. Copy nothing from it.

---

## 2. Decisions, including where this project differs from the technique

| Topic | Decision |
|---|---|
| Toolchain | **FVM, Flutter 3.50.1 / Dart 3.14.0** (already installed: `fvm list`). One `.fvmrc` at the repository root. Never touch the global Flutter. |
| Repository | **One Git repository, a Dart pub workspace** (`workspace:` in the root `pubspec.yaml`). It holds two apps and two shared packages (section 3). *Differs from the technique*, which assumes one app per repository. The folders inside each app and package still follow technique section 2 exactly. |
| Default language | **Arabic is the start locale**, right-to-left; English is the second. `fallbackLocale: en`. *Differs from the technique* (English default), because the store is Arabic-first: the backend defaults `Accept-Language` to `ar`, and the website is Arabic by default. Both languages ship on every screen, as the technique requires. |
| Error envelope | The API answers `{"code": "area.key", "errors": {field: [keys]}, "values": {...}}`, not `message`. `DioService._handleError` reads `code`, `errors` and `values` (section 4.3). *Differs from the technique's* `data['message']`. |
| Status codes | Extra exceptions for **422** (validation and store-rule codes), **426** (update required) and **429** (throttled), on top of the technique's set (section 4.3). |
| State | Cubit + equatable, `BaseStatus`, `Result<T, Failure>`, GetIt, as the technique says. |
| Icons | **`lucide_icons_flutter`** (MIT), the same icon set the website uses (`lucide-react`). Same icons, same meaning, on both. |
| Signature motion | Allowed exceptions to technique section 14.7, limited to the moments listed in section 6.3, each with its own timeline file. Everything else uses `AppMotion`. |
| Animation tech | **Code-drawn vector art** (`CustomPainter` + `AnimationController` + `Interval`), with no Lottie or Rive files. Every shape is built from the real logo geometry and the website palette, so it is on-brand by construction, needs no designer, and can be tested with goldens. Each illustration sits behind a small widget API, so a Rive file can replace it later without touching screens. |
| Paid services | None (technique rule). Google Maps' mobile SDKs have no per-load charge but need a Google Cloud billing account. The map pin is therefore behind a flag and is **off until the owner provides a key** (question Q-A2 in the backend plan). |
| Firebase | Push, Google sign-in and Apple sign-in wait for the Firebase project (Q-A2). Build them now behind `AppEnv.firebaseEnabled`. With the flag off, the app runs fully without them: no Google or Apple buttons, no push registration. |
| Money | Whole Egyptian pounds as integers, always. Format like the website: **Western digits in both languages**: Arabic `89,999 ج.م`, English `EGP 89,999` (`lib/format.ts`). |
| Dates | Cairo time (`Africa/Cairo`), Western digits, long month names: the website's `formatDate` and `formatDateTime`. |

---

## 3. Repository layout

```
al-durra-mobile-apps/
  .fvmrc                         3.50.1
  pubspec.yaml                   workspace: [packages/durra_core, packages/durra_ui, apps/client, apps/delivery]
  analysis_options.yaml          technique §1.3, shared
  tool/check.sh                  pub get · l10n parity (both apps) · format · analyze · test, all members
  tool/sync_web_strings.dart     copies chosen namespaces from the website's i18n into the apps (section 9)
  docs/
    BUILD-PLAN.md                this file
    FLUTTER-APP-TECHNIQUE.md     v2.0, the project's copy
  packages/
    durra_core/                  no UI. Technique §3–§8 and §10–§13 that both apps share:
      lib/src/error/             exceptions, failures, the error-code mapper
      lib/src/network/           NetworkService, DioService, NetworkRequest, interceptors, ClientIdentity
      lib/src/helpers/           MyLogger, CacheStorage, SecureStorage, Json, AppInfo, amount input, phone (E.164)
      lib/src/shared/            BaseStatus, BaseRepository, Paged<T> (Laravel paginator), Money, StoreConfig model
      lib/src/push/              PushService interface + FCM implementation (no-op while Firebase is off)
    durra_ui/                    the design system and the motion layer (sections 5 and 6)
      lib/src/tokens/            ColorManager (raw website tokens), AppColors, AppSize, typography
      lib/src/theme/             AppTheme.light / .dark
      lib/src/brand/             DurraMark geometry, DurraLogo (ar/en wordmarks), DurraLoader, splash choreography
      lib/src/motion/            AppMotion, Reveal, Stagger, signature timelines
      lib/src/illustrations/     van, scooter, box, door, route line, facet confetti, check draw, device art
      lib/src/widgets/           buttons, badges, Price, Eyebrow, cards, inputs, PhoneField, CodeInput, SheetScaffold,
                                 confirmAction, EmptyState, LoadFailedState, skeletons, SwipeToConfirm, DurraRefresh
      assets/fonts/              Alexandria (variable), IBM Plex Sans Arabic 400–700, IBM Plex Sans 400–600 (all OFL)
  apps/
    client/                      technique §2 tree; features listed in section 7
    delivery/                    technique §2 tree; features listed in section 8
```

**Per app:**
- `env/example.json` with `APP_ENV`, `API_BASE_URL` (ending `/api/v1`), `FIREBASE_ENABLED`, `MAPS_ENABLED` and `WEBSITE_URL` (used for the Android Apple-deletion page).
- Its own `assets/translations/{ar,en}.json` and generated `LocaleKeys`.
- Its own launcher icon and native splash.

**Proposed identifiers** (to be confirmed: question Q1 in section 13):

| | Client | Delivery |
|---|---|---|
| Android / iOS id | `com.aldurra.client` | `com.aldurra.delivery` |
| Display name (ar) | الدرة | الدرة للتوصيل |
| Display name (en) | Al-Durra | Al-Durra Driver |

---

## 4. The API contract in code (`durra_core`)

### 4.1 Headers: `ConfigurationInterceptor.onRequest`

| Header | Value | Notes |
|---|---|---|
| `Accept` | `application/json` | |
| `Accept-Language` | `ar` or `en`, from `CacheStorage` | Not the technique's `lang` header. |
| `X-App-Platform` | `android` or `ios` | |
| `X-App-Version` | `AppInfo.version`, the **marketing version only** (`1.4.0`) | Digits and dots only: never send `1.4.0+12`. |
| `X-Client` | `mobile` | Technique §5.7. |
| `Authorization` | `Bearer <token>` | Set by `NetworkService.setToken`. |
| `X-Guest-Token` | The guest token | Client app only. Sent while signed out, **and also** on `/auth/register`, `/auth/login` and `/auth/firebase`, so the guest cart and wishlist merge into the account. |

### 4.2 Global responses: `ConfigurationInterceptor.onError`

- **401:** `SessionCubit.handleUnauthorized()`. This is the technique's single forced logout: clear the token and show sign-in. Skip it on the sign-in calls themselves.
- **426** `app.updateRequired`: `AppConfigCubit.requireUpdate(storeUrl)`. The app gate swaps the whole app for `UpdateRequiredScreen` (logo, message, "Update" button that opens `store_url`; with no URL, "Please update from the store"). `GET /config` and `GET /driver/config` are exempt from the version check, so the gate can always ask.

### 4.3 Errors

**Exceptions.** Each carries `code`, `fieldErrors` (a map of field to message keys) and `values` (a map).

| Status | Exception |
|---|---|
| 422 with `validation` | `ValidationException` |
| 422 with any other code | `RuleException`: a store rule said no |
| 401 | `UnauthorizedException` |
| 403 | `ForbiddenException` (`auth.forbidden`) |
| 404 | `NotFoundException` (`notFound`) |
| 426 | `UpdateRequiredException` |
| 429 | `ThrottledException` |
| 5xx | `InternalServerErrorException` |
| No connection | `NoInternetConnectionException` |
| Send or receive timeout on a write | `OutcomeUnknownException` (technique §14.10) |

**Failures** mirror the exceptions one-for-one. Every `Failure` has `code`, `values` and `fieldErrors`.

**Showing an error:** `MessageUtils.resolve(failure)` looks up `errors.<code>` (for example `errors.cart.maxReached`) with `namedArgs` taken from `values` (`{max}`, `{seconds}`). Unknown codes fall back to `errors.generic`.

**Field errors:** forms show `fieldErrors` under the matching field. The keys are the website's own (`auth.errors.*`, `checkout.errors.*`, and so on), so the text is the website's (section 9).

**Every code an app must translate** (from the handoffs and `APPS-PLAN.md` section 7):

- **Customer:**
  - Phone: `phone.taken`, `phone.same`, `phone.unverified`
  - Codes: `code.invalid`, `code.expired`, `code.throttled` (`seconds`), `code.sendFailed`
  - Email and social: `email.taken`, `social.invalidToken`, `social.unavailable`, `social.linkedElsewhere`
  - Account: `password.alreadySet`, `account.reauthRequired`, `account.orderOpen`, `account.addressLimit`
  - Guest, reviews, orders: `guest.tokenRequired`, `review.notReceived`, `review.locked`, `order.transitionNotAllowed`
  - Cart: `cart.empty`, `cart.unavailable`, `cart.maxReached` (`max`), `cart.promoInvalid`, `cart.promoMin`
  - Checkout: `checkout.governorateUnavailable`, `checkout.promoUnavailable`, `checkout.stockChanged`
- **Driver:** `driver.notAssigned`, `delivery.photoRequired`, `delivery.photoNotAllowed`, `order.transitionNotAllowed`. Sign-in field keys: `phone: failed | throttled | deactivated`.
- **Shared:** `validation`, `auth.unauthenticated`, `auth.forbidden`, `notFound`, `throttled`, `app.updateRequired`.

### 4.4 Paging, money, images and phones

- **`Paged<T>`** parses Laravel's `data`, `links` and `meta` (`current_page`, `last_page`, `per_page`, `total`). Lists load the next page when they come within one screen of the end. Each list cubit keeps `items`, `page`, `hasMore`, `listStatus` and `moreStatus`, so loading page 2 never blanks page 1.
- **`Money`** is an `int` of pounds with `format(locale)`, matching the website (section 2). It shows a left-to-right mark on signed amounts (technique §15.1), for example a settlement difference of `-100`.
- **Images** come as `{src, srcset}` (WebP at 400, 800 and 1200 pixels wide). `DurraImage` picks the smallest width ≥ the widget's width × device pixel ratio and uses `cached_network_image` with `memCacheWidth`. When there's no image, it draws the website's **DeviceArt** fallback: phone, tv or appliance on a sand, ink or gold tone, from the product's `art` and `artTone`. Port it from `resources/js/components/commerce/device-art.tsx` into a painter.
- **Phones:** the API wants **E.164** (`+201001234567`). Build it on the device with `phone_numbers_parser` (MIT, libphonenumber metadata). `PhoneField` copies the website's pattern (`docs/phone-input-pattern.md` in the backend):
  - one field, with an `EG +20 ▾` button at its start
  - a searchable country sheet that matches name, ISO code or dial code; country names in the current language
  - no flag emoji
  - always left-to-right, even in Arabic
  - Egypt by default; Arabic digits accepted
  - keeps what was typed when it doesn't parse

  Driver sign-in takes `01…` or `+20…` as typed.

---

## 5. The design system (`durra_ui`): the website, exactly

### 5.1 Colour tokens (`ColorManager`, from `resources/css/app.css`)

| Token | Light | Dark | ColorScheme / AppColors |
|---|---|---|---|
| background (page) | `#FAFAF9` | `#0C0A09` | `scaffoldBackgroundColor`, `colors.page` |
| foreground | `#0C0A09` | `#FAFAF9` | `onSurface`, `colors.heading` |
| card | `#FFFFFF` | `#171412` | `surface`, `colors.surface` |
| primary (fill) | `#1C1917` | `#FAFAF9` | `primary` |
| primary-foreground | `#FAFAF9` | `#1C1917` | `onPrimary` |
| secondary | `#F2EFEC` | `#201D1A` | `surfaceContainerHigh`, `colors.surfaceRaised` |
| muted | `#F4F2EF` | `#201D1A` | `surfaceContainerHighest` |
| muted-foreground | `#6B6560` | `#A8A29E` | `onSurfaceVariant`, `colors.muted` |
| **accent (gold)** | `#A16207` | `#D9A441` | `secondary`, `colors.accent` |
| accent-foreground | `#FFFFFF` | `#1C1917` | `onSecondary` |
| accent-ink (gold text) | `#7C4A03` | `#E0B25C` | `colors.brand` (gold as text or icon) |
| accent-soft | `#F6EEE1` | `#241C0F` | `secondaryContainer` |
| accent-line | `#E7D3AE` | `#4A3A1E` | `colors.accentLine` (hairlines, light-tone mark) |
| border | `#E7E3DF` | `#2A2622` | `outline` |
| input | `#DED9D4` | `#35302B` | `outlineVariant` (field borders) |
| ring (focus) | `#A16207` | `#D9A441` | focus border |
| destructive | `#B42318` | `#F04438` | `error`, `colors.danger` |
| success | `#067647` | `#47CD89`* | `colors.success` |
| warning | `#B54708` | `#FDB022`* | `colors.warning` |
| night | `#12100F` | `#12100F` | `colors.night` (hero and splash, the same in both modes) |
| night-soft | `#1C1917` | `#1C1917` | `colors.nightSoft` |

\* The website has no dark success or warning. These are the lifted dark values from the same palette family (technique §14.6). Every other value is copied, not chosen.

- **Hero gradient:** radial, centred at 78% across and 8% down, radius about 115% × 85%: `#312A25` at 0%, `#1A1715` at 46%, `#12100F` at 100%. A giant DurraMark sits behind it in accent at 5.5% opacity, bleeding off the top end corner.
- **Shadows:**
  - **card:** `0 1 2 rgba(28,25,23,.04)` + `0 8 24 -12 rgba(28,25,23,.12)`
  - **lift:** `0 2 4 rgba(28,25,23,.05)` + `0 18 40 -20 rgba(28,25,23,.24)`

  Both are static; shadows never animate.
- **Gold hairline:** a horizontal gradient, transparent → accent-line → transparent.
- **Gold rule:** 1 × 48 dp in accent, placed before every eyebrow.

### 5.2 Type

| Role | Font | Weight | Notes |
|---|---|---|---|
| Body, UI | **IBM Plex Sans Arabic** (its Latin glyphs too) | 400 / 500 / 600 | Paragraph line height 1.75 (Arabic 1.8); controls tighter. This is the technique's `AppFont`. |
| Headings, display | **Alexandria** (variable) | 600 | Line height 1.25 (Arabic 1.32). Letter spacing −0.01em in English only. |
| Prices, numbers, model names, brand eyebrow | **IBM Plex Sans** with `FontFeature.tabularFigures()` | 400–600 | Always left-to-right (`Directionality.ltr`), as the website's `.latin` and `<bdi>`. |

**Scale** (in dp; the website's rem × 16, tightened for phones):

| Style | Size |
|---|---|
| displayHero | 32 (Arabic 30) |
| titleSection | 24 |
| titleCard | 17 |
| productName | 14.5 / 500 |
| body | 14.5 |
| bodySmall | 13 |
| label | 13 / 500 |
| eyebrow | 11.5 / 500, accent-ink |
| brandEyebrow | 10, Latin, uppercase, letter spacing 0.18em, muted |
| price | 15 / 600 |
| priceHero | 26 / 600 |

Text scale is followed up to 1.3× (technique §20).

### 5.3 Shape and size (`AppSize`)

- **Radii:** sm 4, md 8, lg 12, xl 16, 2xl 24 (the website's `--radius-*`).
  - Buttons and inputs: **md 8**. Never pill-shaped.
  - Product cards: **lg 12**.
  - Category cards and sheets: **xl 16**.
  - Hero spotlight: **xl**.
  - Badges: **sm 4**.
- **Buttons:** heights sm 36, md 44, lg 48. Padding 14, 20 and 28.
- **Minimum touch target:** 44.

### 5.4 Components: ported from `resources/js/components`

| Widget | Mirrors | Spec |
|---|---|---|
| `DurraButton` | `ui/button.tsx` | Variants: **primary** (charcoal fill), **gold** (accent fill; pressed accent-ink), **outline** (1 dp primary at 15%), **light** (on night: white 25% border, white 5% fill), **ghost**, **link** (accent-ink). Disabled at 45% opacity. Busy: `ButtonSpinner.onButton()` with the button locked (technique §14.10). Press: scale 0.97 over `AppMotion.micro`. |
| `DurraBadge` | `ui/badge.tsx` | neutral, gold, **ink** (discount `−12%` in Latin), outline, success, danger. Radius 4, 11 sp, 500. |
| `Price` | `ui/price.tsx` | Latin, tabular, left-to-right; optional compare-at price with a line through it. |
| `Eyebrow` + `SectionHeading` | `home.tsx` `SectionHeading` | Gold rule + accent-ink label, title (Alexandria), muted description. |
| `ProductCard` | `commerce/product-card.tsx` | Border at 80% opacity, radius 12, 4:5 image, wishlist heart top-end, badge stack top-start (discount ink, New gold), brand eyebrow, two-line name, stars only when `reviewCount > 0`, "From" when `hasManyVariants`, price and compare-at, "Out of stock" in destructive, quick-add button bottom-end. Pressed: border becomes accent-line, card shadow becomes lift (a static cross-fade of two layers, not an animated shadow), image scales 1.04. |
| `CategoryCard` | home categories | DeviceArt on sand (16:10), name, Latin count, two-line blurb, accent-ink call to action with an arrow (mirrored in Arabic). |
| `ShipmentProgress` | `tracking/shipment-progress.tsx` | The five steps placed → packed → inTransit → outForDelivery → delivered, from the API's `trackingStep` and `isProblem`, plus the timeline list. The client app wraps it in the animated route strip (section 6.3). |
| `DurraField`, `PhoneField`, `CodeInput` | `ui/field.tsx`, `phone-field.tsx`, `code-input.tsx` | Border `input`, radius 8, focus 2 dp ring colour, errors under the field. `CodeInput`: 6 boxes, always left-to-right, paste and autofill (`AutofillHints.oneTimeCode`), Arabic digits accepted. |
| `DurraLogo` | `brand/logo.tsx` | Mark + wordmark. **Arabic:** `الدرة` (Alexandria 600) over a 14 dp gold rule + `إلكترونيات` (muted, small). **English:** `AL-DURRA` (Plex, 600, letter spacing 0.2em) over `GROUP` (letter spacing 0.42em). Tones dark and light (mark in accent-line on night). |
| `EmptyState`, `LoadFailedState`, `SheetScaffold`, `confirmAction`, skeletons | technique §14.2, §14.8, §14.9 | Skeletons mirror each real card exactly. |

### 5.5 The DurraMark geometry (the base of every brand animation)

Five polygons in a `-10 -6 400 318` view box, copied from `brand/logo.tsx`:

```dart
const durraBlades = <List<Offset>>[
  [Offset(125, 0), Offset(252, 0), Offset(213, 210), Offset(157, 210)], // 0 crown
  [Offset(85, 50), Offset(25, 113), Offset(147, 277)],                  // 1 inner start
  [Offset(292, 50), Offset(352, 113), Offset(230, 277)],                // 2 inner end
  [Offset(27, 160), Offset(-3, 193), Offset(118, 306)],                 // 3 outer start
  [Offset(350, 160), Offset(380, 193), Offset(259, 306)],               // 4 outer end
];
```

`DurraMarkPainter(progress per blade: offset, rotation, scale, stroke-to-fill, sheen)` draws every mark in both apps: static, loader, splash, refresh, seal and confetti. Paths are built once and cached; the painter repaints from its `Listenable` only.

---

## 6. Motion

### 6.1 Rules (technique §14.7, kept)

- `AppMotion` durations everywhere: 120, 200, 300, 420, and 180 when leaving. Entry curve: the emphasized decelerate.
- **Only transform and opacity.** No animated blur, `BackdropFilter` or shadow.
- Painters sit in a `RepaintBoundary` and repaint through `repaint:`, never `setState`.
- No `Future.delayed`. Pauses are dead time at the head of an `Interval`.
- Reduced motion (`AppMotion.reduced`) renders the **end state** of every animation, including the signature moments, which show their final frame.
- **Haptics** through one `Haptics` helper: `selectionClick` when a threshold is crossed, `lightImpact` when something is added, `mediumImpact` when a step is confirmed, `heavyImpact` for the driver's cancelled-order alert.
- **Budget:** 60 fps in **profile** mode on a mid-range Android phone (about Galaxy A15 class). Check with the performance overlay before closing each motion task.

### 6.2 Everyday motion (both apps)

- **Screen transitions:** shared-axis horizontal, 300 ms, mirrored in Arabic (forward moves leftward). Detail screens open with a container transform from the tapped card.
- **List entrance:** `Reveal` (fade + 12 dp rise), staggered with `AppMotion.stagger(i)`. Runs **once per load only**, never on scroll back.
- **Status chips:** colour cross-fade over 200 ms when a status changes.
- **Numbers that change** (cart total, cash held, badge count): rolling digits per column, 300 ms.
- **Bottom navigation:** the active icon rises 2 dp and gets a gold dot under it. The cart badge bumps (scale 1 → 1.25 → 1) when the count changes.
- **Skeletons** shimmer while content loads; content cross-fades in (technique §14.2).

### 6.3 Signature moments

Each one has a timeline file in `durra_ui/lib/src/motion/signature/` (named intervals in milliseconds, one controller), a golden test of key frames, and the reduced-motion end state. Long ones are skippable with a tap.

#### A. The facet assembly: splash and app launch (both apps)

The idea: *durra* means pearl. The logo is five cut facets around a point of light. It is built in front of you, facet by facet, like a jeweller setting a stone.

**Why not cubes:** a grid of cubes would fight the mark's angular blades. Its own facets *are* the pieces, so assembling them is the brand's own story.

| ms | What happens |
|---|---|
| 0 | The native splash (`flutter_native_splash`) is plain **night `#12100F`**, so the first Flutter frame matches it with no flash. On Android 12+, the icon is the mark on night. |
| 0–250 | The hero radial gradient fades in over night. |
| 150–450 | **Pearl glint:** a soft accent dot at the mark's centre scales 0 → 1.15 → 0.6. |
| 300–1150 | **Facets fly in.** Each blade starts about 240 dp out from the centre along its own direction, rotated ±35–60°, at scale 0.6 and opacity 0. It travels a slight arc to its place with a small overshoot (easeOutBack), drawn as a **1.5 dp accent-line outline** in flight. Order 3, 4 (base) → 1, 2 → 0 (crown last), 90 ms apart, 520 ms each. |
| on landing | Each blade **fills** with accent (outline → fill over 160 ms), a one-frame brighter flash, and `selectionClick` on the crown. |
| 1150–1550 | **Sheen:** a 30° white band (alpha 0 → 0.35 → 0) slides across the finished mark through a `ShaderMask`. Only the gradient's transform moves. |
| 1300–1900 | **Wordmark.** **Arabic:** `الدرة` revealed by a clip growing from the start edge; the 14 dp gold rule grows from 0; `إلكترونيات` fades up 8 dp. **English:** the letters of `AL-DURRA` slide in from wide spacing to 0.2em (each letter is translated; no re-layout), then `GROUP` fades in. |
| 1900–2150 | **Tagline:** `تقنية تليق بك` / `Technology worth your name`, muted. **Delivery app:** `السائق` / `DRIVER` in a small gold badge instead, with a road line that draws under the wordmark. |
| exit | When bootstrap has finished **and** the timeline is done, the mark flies to the logo in the home app bar (`Hero`) while the rest fades out over 180 ms. If bootstrap ends in sign-in or the update screen, the mark settles into that screen's logo the same way. |

Bootstrap runs **in parallel** with the timeline and never waits on it: config, session restore, and the guest token (client app only).

#### B. `DurraLoader`: blocking waits (both apps)

Used for full-screen waits only: placing an order, signing in, deleting the account, uploading a photo. Content still uses skeletons, and buttons still use `ButtonSpinner` (technique).

- The five blades sit in place, dim (accent-line).
- A **gold highlight runs blade to blade** (3 → 1 → 0 → 2 → 4), 900 ms per cycle, opacity only. It uses one ticker and stops when the widget is disposed.
- Sizes 24, 40 and 72.
- Reduced motion: a static gold mark, with a "Loading" semantics label.

#### C. `DurraRefresh`: pull to refresh (every list in both apps)

Built on `custom_refresh_indicator` (MIT).

- The pull distance drives the facet assembly: at 0% the blades are scattered, at 100% they're assembled.
- Crossing the threshold gives `selectionClick` and a sheen.
- While refreshing, it shows the `DurraLoader` chase.
- On completion, the mark scales down and fades out.

#### D. Client: add to cart

1. The product image (snapshot) flies along a quadratic arc from its card or gallery to the cart tab icon, over 520 ms, scaling 1 → 0.18 and fading at the end. It flies in an `Overlay`.
2. On arrival, the cart icon gives a small shake (±6°, 2 cycles) and the badge bumps and rolls to the new count.
3. `lightImpact` fires.

When the API refuses (`cart.maxReached`), there is no flight: a snackbar shows the reason with `{max}`.

#### E. Client: wishlist burst

- **Save:** the heart fills with accent, and **five small blade-shaped facets** burst outward from it and fade (360 ms).
- **Unsave:** the heart simply empties.

#### F. Client: "the Durra box", after an order is placed (about 3.2 s, skippable)

This is the customer's version of "the car that delivers". The order is packed, sealed with the brand, and driven off to them. The route the van leaves behind becomes the order's progress bar.

| ms | What happens |
|---|---|
| 0–600 | A charcoal box (lid open, accent-soft inside) rises from the bottom. Up to three product thumbnails from the order drop into it one by one (scale down + fall, 90 ms apart). |
| 600–1100 | The lid closes on its hinge; a **gold ribbon** draws itself across the lid and down the front (path-metric stroke). |
| 1100–1450 | **The seal:** the DurraMark stamps onto the front as a gold seal (scale 1.4 → 1, overshoot), with `mediumImpact`. |
| 1450–2500 | A **minimal electric van** drives in from the trailing side and stops. The van is charcoal, with a gold stripe and the mark on its side. The box hops into the back in an arc, the doors close, and the van drives off toward the reading direction, leaving a **dotted gold route line**. |
| 2500–3200 | The route line morphs into the **five-step progress** of the confirmation screen, with step 1 lit. **Facet confetti** falls: 24 blade-shaped pieces in gold, accent-line and charcoal, with spin and drift. The confirmation card rises with the order reference in Latin, the total, the payment method, and two buttons: "Track order" and "Continue shopping". |

#### G. Client: the live route strip (order page)

The website's five-step progress becomes a horizontal road with five stops.

| Order status | What the van does |
|---|---|
| Normal step | The van is parked at the current stop. On opening, it drives once from the previous stop to the current one (900 ms). |
| `out_for_delivery` | The wheels turn and the body bobs gently for **three cycles, then stops** (no endless loop). |
| `failed_attempt` (`isProblem`) | The van waits at its stop with a small amber flag. The stop node pulses once. |
| `delivered` | The last stop is a small house: its door opens, a box appears on the step, and a check draws itself. |
| `cancelled` or `returned` | No route: a calm, muted strip with the website's warning line. |

Below the strip sits the timeline list, as on the website.

#### H. Delivery: swipe to confirm (every status step)

Drivers are on the move. A swipe can't be triggered by a pocket tap, and it feels deliberate.

- **Track:** 56 dp, radius md, secondary fill, with the action label centred: "اسحب لتأكيد الاستلام" or "Swipe to confirm pickup".
- **Thumb:** a 48 dp accent chip with a **scooter** glyph. It follows the finger in the reading direction (from the right in Arabic).
- **Past 85%:**
  1. The thumb snaps to the end, the track fills with accent from start to end, and speed lines trail behind the scooter. `mediumImpact`.
  2. The thumb turns into a `ButtonSpinner` while the request runs.
  3. **Success:** the spinner morphs into a check, and the next step's slider slides in.
  4. **Failure:** the thumb springs back with a short shake, and a snackbar shows the reason.
- **Accessibility:** a `Semantics` custom action ("Confirm pickup") performs the same call with a screen reader.
- **One slider per step:** "Picked up", "Out for delivery", "Delivered". "Couldn't deliver" is an outline button, never a swipe, so it can't happen by accident.

#### I. Delivery: delivered (about 3.5 s, skippable)

| ms | What happens |
|---|---|
| 0–400 | A road line draws across the bottom third. |
| 300–1400 | A **scooter with a rider and a Durra delivery box** rides in from the trailing side, wheels turning, speed lines, and slows to a stop beside a door (charcoal door, gold frame). |
| 1400–1900 | The box hops from the scooter onto the doorstep, and the door frame glows gold (opacity). |
| 1900–2400 | A large **check strokes itself** inside a gold ring, with a success haptic. |
| 2300–3200 | **Cash orders:** "تم تحصيل" / "Collected" with `cashCollected` counting up in rolling Latin digits (`10,050 ج.م`). **Card orders:** "Paid by card: nothing to collect". |
| 2600–3500 | Facet confetti falls. Two buttons appear: "Next order" (the next active order, if any) and "Back to orders". |

#### J. Delivery: couldn't deliver (calm, about 1.2 s)

- The scooter brakes to a stop, and a small amber sign carrying the reason's icon drops in and settles.
- The message reads: "Staff will decide the next step".
- No confetti, no celebration.

#### K. Delivery: out for delivery

A short route line draws from a **warehouse** icon to a **pin** icon, and the scooter leaves the warehouse along it (1.2 s). Then the card's status chip cross-fades.

#### L. Delivery: push moments in the foreground

| Push | What the driver sees |
|---|---|
| `assigned` | An "order assigned" card **drops from the top** (spring, `mediumImpact`). The list refreshes, and the new row expands into place. |
| `unassigned` | The row slides out toward the end and collapses. |
| `cancelled` | A **blocking alert** with a red edge and `heavyImpact`: "Don't deliver order AD-…". This is the one place a dialog interrupts, because delivering a cancelled order costs the store. |

### 6.4 Illustration style (one look for every drawing)

- Flat geometry, 2 dp strokes, round joins.
- Charcoal `#1C1917` bodies, accent gold details, accent-soft fills, white highlights at 35%.
- The **Durra mark** appears on the van, the box and the scooter's box.
- No outlines in pure black. In dark mode, the bodies use `#201D1A` with accent-line strokes, so they stay visible on `#0C0A09`.
- Each illustration is a painter with a `progress` input, tested as goldens at 0, 0.5 and 1.

---

## 7. The client app: every website feature

### 7.1 App structure

- **Gate:** splash (6.3 A) → `GET /config` → 426? `UpdateRequiredScreen` → guest token → session restore → **Home**. Signing in is never forced before browsing; the website lets guests browse, cart and wishlist.
- **Bottom navigation, five tabs:**
  1. Home (الرئيسية)
  2. Shop (المتجر)
  3. Cart (السلة), with a count badge
  4. Wishlist (المفضلة)
  5. Account (حسابي): when signed out, it shows the sign-in panel and the store pages
- Search is a tappable field at the top of Home and Shop.
- **App-lifetime cubits (GetIt):**
  - `AppConfigCubit`: config, store info, sign-in methods, update required
  - `SettingsCubit`: theme, locale
  - `SessionCubit`: token, user, guest token
  - `CartCubit`: the whole cart, as every cart call returns it
  - `WishlistCubit`: the set of `productIds`, which drives every heart
- **Changing the language** reloads translated data (home, catalogue, cart), because the server translates fields. It also sends `PATCH /me {locale}` when signed in, so emails and pushes follow.

### 7.2 Website page → app screen → API

| Website page (`resources/js/pages`) | App screen | API | Must-haves |
|---|---|---|---|
| `home.tsx` | **Home** | `GET /home` | Night hero with eyebrow, two-line title (line 2 in accent-line), description, "Shop now" (gold) and "Browse categories" (light), note; a spotlight card (image, "This week's picks" eyebrow, name, price, "Discover"). Categories (eyebrow, title, description, `CategoryCard`s). Featured products rail with "View all". Brands strip. Trust row: warranty, 14-day returns, cash on delivery, delivery and install (`home.trust`). The skeleton mirrors the hero and sections. |
| `shop/index.tsx`, `category/show.tsx`, `brand/show.tsx` | **Shop / listing** (one screen, preset filters) | `GET /products` | Two-column grid, infinite paging, `DurraRefresh`. A **filter sheet** built from `facets`: category, brands (multi-select with counts), price range slider (min to max), in stock. A **sort sheet**: `featured`, `newest`, `price_asc`, `price_desc`, plus `relevance` when searching. Applied-filter chips with "Clear filters". A filter matching nothing shows `EmptyState` with "Clear filters". |
| search (header) | **Search** | `GET /products?q=` | Debounced 300 ms; **only the latest query's answer is drawn** (technique §14.10); recent searches in `CacheStorage`; results reuse the listing. |
| `brand/index.tsx` | **Brands** | `GET /brands` | Grid of brands, each opening the listing filtered by that brand. |
| `product/show.tsx` | **Product** | `GET /products/{slug}`, `GET /products/{slug}/reviews` | Swipeable gallery with dots, pinch-to-zoom full screen (1200 px), container transform from the card. Brand eyebrow, name, rating summary. `ProductPurchase`: price + compare-at; stock line (out of stock in destructive, "Only {count} left" in warning at the low-stock threshold); **variant chips** (40 dp, radius md); quantity stepper capped at `min(stock, 10)`; "Add to cart" (primary, lg) with the flight (6.3 D); heart. Description, **specs** table, reviews (stars, 20 newest, "See all" paged), and **write or edit a review** from `reviewForm` (`canWrite`, `mine.status` pending / rejected / approved, then locked). |
| `cart/show.tsx` | **Cart** | `/cart`, `/cart/items`, `/cart/promotion` | Lines with image, name, variant, price and a stepper (0 removes; swipe to remove with undo); promo field (apply or remove; `cart.promoInvalid` / `cart.promoMin`); totals with discount; **free-delivery progress bar** toward `store.freeShippingThreshold` ("{amount} away from free delivery", fills in gold); `cart.unavailable` lines flagged. "Checkout" → sign in or complete account if needed (7.3). |
| `wishlist/index.tsx` | **Wishlist** | `GET /wishlist`, `POST /wishlist/{slug}` | Grid of `ProductCard`s; removing animates the card out; the empty state links to Shop. |
| `checkout/show.tsx` | **Checkout** (one scrolling screen, three sections) | `GET /checkout?governorate_id=`, `POST /checkout` | **Address:** saved addresses as selectable cards (default first) or a new address form (recipient, `PhoneField`, governorate picker showing **fees**, city, street, building, notes, optional **map pin** when `MAPS_ENABLED`, "Save address" when `canSaveAddress`). **Payment:** `paymentMethods` (cash on delivery, card) as radio cards. **Summary:** lines, subtotal, discount, shipping (recalculated when the governorate changes), total. "Place order" → `DurraLoader` → the Durra box (6.3 F) → Confirmation. **Errors:** `checkout.stockChanged` (reload the cart, highlight what changed, stay); `checkout.promoUnavailable` (the code was removed, show the new total); `checkout.governorateUnavailable`; `phone.unverified` (complete the account). |
| `order/show.tsx` | **Order** | `GET /orders/{reference}` | Route strip (6.3 G) + timeline; items, each with **"Review"** when `reviewable`; totals; address; payment; **Cancel** when `canCancel` (`confirmAction`, destructive); **Reorder** (`POST …/reorder`): a sheet lists what was `added` and what was `skipped`, then "Go to cart". |
| `account/show.tsx` (order history) | **Orders** | `GET /orders` | Paged cards: reference (Latin), status chip (problem = danger, delivered = success, otherwise gold or neutral), date, item count, total. |
| `account/show.tsx` | **Account** | `GET/PATCH /me` and the rest of section 7.3 | Profile (name), phone (verified badge, change), email (+ `pendingEmail` "waiting for confirmation", resend), password (change, or **set a first password** when `hasPassword` is false), **sign-in methods** (Google and Apple link buttons when Firebase is on), **addresses** (list of up to 10, add, edit, default, delete), language, theme (system / light / dark), **delete account**, sign out. |
| `account/phone.tsx` | **Complete your account** | `/me/code` `set_phone` → `/me/code/verify` → `PUT /me/phone` | Shown before checkout to Google or Apple accounts without a phone. `phone.taken` explains: "sign in to that account and link Google/Apple there". |
| `auth/login.tsx` | **Sign in** | `POST /auth/login` | One field, "Phone or email", plus password. Google and Apple buttons when `signInMethods` lists them. Links to "Create account" and "Forgot password". After 5 wrong tries, show the throttled message. Returns to where the customer came from (checkout, review, wishlist). |
| `auth/register.tsx` + `verify-phone.tsx` | **Create account** | `/auth/code` (`register`) → `/auth/code/verify` → `/auth/register` | Step 1: name, phone, email (optional), password + confirm. Step 2: the six-digit code with a 60 s resend countdown (`code.throttled` sets it to `values.seconds`). The 5th wrong code gives `code.expired`, which offers "Send a new code". |
| `auth/forgot-password.tsx`, `reset-password-code.tsx` | **Forgot password** | `/auth/password/email`, or `/auth/code` (`reset_password`) → verify → `/auth/password/reset` | Choose email link or phone code. The same neutral answer for unknown accounts. After a reset, **every device is signed out**: sign in again. |
| `pages/about.tsx`, `branches.tsx`, `faq.tsx`, `contact.tsx` | **About, Branches, FAQ, Contact** | `/about`, `/branches`, `/faqs`, `/contact` | Branches: cards with address, hours and phone, each with "Call" and "Directions" (external map URL). FAQ: an animated accordion. Contact: name, email, `PhoneField`, subject (the website's `ContactSubject` values), message. **No newsletter anywhere** (removed 2026-12-18). |
| `policies/index.tsx`, `show.tsx` | **Policies** | `/policies`, `/policies/{slug}` | A section list, then a reader with sections and a sticky contents chip row. |
| `errors/not-found.tsx`, `server-error.tsx` | `LoadFailedState` / not-found view | | A 404 order or product, from a push or a link, shows "not found" with a way back. |
| store contact (header/footer) | **Help sheet** in Account | `/config` `store` | Hotline (call), WhatsApp (`wa.me`), email; payment methods. |

### 7.3 Account flows that need care

- **Guest token:** on first launch, `POST /guest-token` → `SecureStorage`. Send it while signed out and on sign-in calls (section 4.1). If a cart call answers `guest.tokenRequired`, get a new token and retry once.
- **After sign-in or register:**
  1. Store the token.
  2. Reload the cart and wishlist (they merged on the server).
  3. Register the push token (section 10).
- **Device name:** from `device_info_plus` (for example "Pixel 8" or "iPhone 16"). It's the same every time, so signing in again on the same phone replaces the old token.
- **Delete account**, picked by what the account has:
  1. With a password: ask for the password.
  2. Else with a verified phone: a `delete_account` code.
  3. Else: a fresh Google or Apple sign-in (`id_token` less than 5 minutes old).
  4. **With Apple linked:** on iPhone, sign in with Apple again → Firebase `revokeTokenWithAuthorizationCode` → `DELETE /me`. On **Android**, open `${WEBSITE_URL}/${locale}/account` in the browser instead.
  5. `account.orderOpen` explains why it's blocked.

  Use `confirmAction` (destructive) and `DurraLoader`. Afterwards, clear everything and return to Home as a guest.
- **Password change** signs out other devices; **password reset** signs out all of them. Any 401 → sign-in.

---

## 8. The delivery app: every driver feature

### 8.1 App structure

- **Gate:** splash (6.3 A, driver variant) → `GET /driver/config` → 426? → session restore (`GET /driver/me`) → **Orders**, or **Sign in**.
- There is no sign-up and no guest mode. Drivers get their phone and password from staff.
- **Bottom navigation, four tabs:** Orders (الطلبات), History (السجل), Cash (النقدية), Profile (حسابي).
- **Privacy, a hard rule:**
  - Customer name, phone and address live **in memory only**, inside `ActiveOrdersCubit`.
  - They are never written to `CacheStorage` or `SecureStorage`, and never logged (`MyLogger.redact`).
  - They are cleared on sign-out and on any 401.
  - History never shows them (the API doesn't send them).
- **Online only:** there is no offline queue. While offline (`connectivity_plus`), the step controls are disabled under a banner: "You're offline: steps need a connection".

### 8.2 Screens

| Screen | API | Must-haves |
|---|---|---|
| **Sign in** | `POST /driver/auth/login` | Logo; phone (`01…` or `+20…`, left-to-right, number keypad); password with show / hide; `device_name`. **Errors on the phone field:** `failed`, `throttled` (wait a minute), `deactivated` ("Your account was deactivated: contact the store"). The store hotline comes from `/driver/config`. |
| **Orders** (home) | `GET /driver/orders` | A header with a greeting and the driver's name, then three stats: active orders, **cash to collect** (the sum of `amountToCollect`, worked out in a pure, unit-tested domain function), and orders out now. **Sections** in workflow order: *To pick up* (`confirmed`, `packed`), *With me* (`picked_up`), *Out for delivery*, *Needs a new try* (`failed_attempt`). Order cards show: reference (Latin), status chip, recipient, governorate and city, item count, amount to collect (Cash on delivery badge) or "Card", and a photo indicator. `DurraRefresh`; refresh on opening and on return to the foreground. Empty: the scooter resting beside the mark, "No orders right now. We'll notify you." |
| **Order detail** | `GET /driver/orders/{reference}` | **Amount to collect** in large type (or "Paid: nothing to collect"). Recipient, with **Call** (`tel:`) and **Navigate**: a choice of Google Maps (`google.com/maps/dir/?api=1&destination=lat,lng`, or the address text when there's no pin) or Waze (`waze.com/ul?ll=lat,lng&navigate=yes`, or `?q=`). Full address and notes, items (name, variant, SKU, quantity), payment method, placed date. **Step area:** shows the one next action as a swipe (6.3 H). |
| **Step: Picked up** | `POST …/picked-up` | Shown only when `packed`. When `confirmed`: "Waiting for the warehouse to pack it". |
| **Step: Out for delivery** | `POST …/out-for-delivery` | From `picked_up` or `failed_attempt`; then animation 6.3 K. |
| **Step: Photo** | `POST …/photo` (multipart `photo`) | While `out_for_delivery`: "Take a photo" opens the camera (`image_picker`, max width 2000, quality 80, with a check that it's under 8 MB). Upload with a progress ring. Retake replaces the photo. The photo is optional unless the server answers `delivery.photoRequired`; then the delivered swipe is locked until a photo is uploaded, with the reason shown. |
| **Step: Delivered** | `POST …/delivered` | The swipe → celebration (6.3 I) with `cashCollected`. |
| **Couldn't deliver** | `POST …/failed` | A sheet (`SheetScaffold`, can't be dismissed by dragging) with the five reasons as big radio tiles (`no_answer`, `wrong_address`, `refused`, `reschedule`, `other`) and an optional note (up to 500 characters, with a counter: "Staff will read this"). Confirm → 6.3 J. |
| **History** | `GET /driver/history` | Paged: reference, result chip, date and time, total, payment, cash collected. No customer details. |
| **Cash** | `GET /driver/cash`, `GET /driver/settlements` | **Cash held** as a large rolling counter, then the unsettled orders (reference, delivered at, amount). Below them, settlements (paged): received at, amount, received, **difference** (negative in danger, with a left-to-right mark), note. |
| **Profile** | `GET /driver/me` | Name, phone (formatted); language; theme; store contacts; app version; **Sign out** (`confirmAction`) sending `device_token`. |

### 8.3 Step rules (from the driver handoff)

- **Safe to repeat.** On a timeout (`OutcomeUnknownFailure`), automatically send **the same call once more**. The server answers 200 if the step already happened. Only a second failure is shown to the driver.
- **`driver.notAssigned`:** snackbar "This order was given to another driver", remove the order (animation 6.3 L), refresh.
- **`order.transitionNotAllowed`:** refresh the order and show its real status.
- **`404` on detail:** the order has left the active list. Pop back to the list and refresh.
- The photo first, then delivered: two separate calls, so a weak connection can retry the photo alone.

---

## 9. Localisation

- easy_localization, technique §15. **Start locale: `ar`.** Every key in both files from the first commit, and `tool/l10n_check.dart` in `check.sh`.
- **Reuse the website's own words.** `tool/sync_web_strings.dart` reads `../al-durra-store-backend/resources/js/i18n/{ar,en}.json` and copies these namespaces into each app's translations, under `web.*`, converting `{name}` placeholders to easy_localization `namedArgs`:
  - **Client app:** `brand`, `nav`, `actions`, `home`, `product`, `shop`, `cart`, `wishlist`, `checkout`, `order`, `tracking`, `auth`, `account`, `brands`, `brandPage`, `common`, `about`, `branches`, `contact`, `faq`, `policyPage`, `paymentMethods`, `phone`, `errors`
  - **Delivery app:** `brand`, `common`, `order`, `paymentMethods`, `phone`, `errors`

  Run it whenever the website copy changes. Plurals (`use-intl` ICU) become easy_localization `plural()` keys. Add the converter cases as you meet them.
- App-only copy (onboarding, motion captions, driver screens, error codes not on the website) lives under `app.*` and is written in both languages. **The Arabic must be natural Egyptian-market Modern Standard Arabic, like the website's**, not a literal translation.
- Latin data stays Latin inside Arabic text: references, SKUs, model names and prices are wrapped left-to-right (technique §15.1).
- Server data arrives already translated (`Accept-Language`). Never translate it again on the device.

---

## 10. Push notifications (both apps, from `2026-12-16-1912-push.md`)

- `firebase_core`, `firebase_messaging`, `flutter_local_notifications` (all free), behind `AppEnv.firebaseEnabled`.
- **Register** `POST /me/devices` (client) or `POST /driver/me/devices` (driver) with `{token, platform}`:
  - after sign-in
  - on every `onTokenRefresh`
  - on launch when signed in
- **Unregister:** send `device_token` with the sign-out call. Ignore pushes while signed out.
- **Foreground:** show an in-app card (6.3 L for drivers; a top toast for customers) and refresh the affected cubit.
- **Taps**, from background or terminated (`getInitialMessage` + `onMessageOpenedApp`), routed by `data.type`:

| `data.type` | Opens |
|---|---|
| `order` | Order `{id}` |
| `review` | Product `{id}` (the slug) |
| `account` | Account |
| `driver_order` | Driver order `{id}`. On a 404, open the list instead. `data.event` is `assigned`, `unassigned` or `cancelled` (6.3 L). |

- Android channels:
  - `orders`, default importance
  - `driver_urgent`, high importance, for cancellations
- iOS: request permission **after** the first order or the first sign-in, with a short explanation sheet first. Never at launch.

---

## 11. Quality: what "done" means for every screen

1. `tool/check.sh` is green: format, both-language key parity, `flutter analyze` at zero issues, every test.
2. **Tests** (technique §16):
   - Model parsing from the **handoff example JSON**, saved as fixtures in `test/support/fixtures/`.
   - Cubits for success, empty and error, plus every error code the screen handles.
   - A `pumpApp` widget test for anything with money, a form or a step action.
   - **Goldens** for the brand painters at their key frames.
3. **UI gallery** PNGs for every main screen: 390×844 light, dark and **Arabic**; 360×640; landscape; tablet; **1.3× text**. Look at them before calling the screen done.
4. **Accessibility:** 44 dp targets, labels on icon buttons and painters (`Semantics`), contrast ≥ 4.5:1 tested over `AppColors` (gold text uses accent-ink, never accent, on light backgrounds).
5. **Motion:** profile mode on a real mid-range Android phone with the performance overlay, no red frames; the reduced-motion end state checked.
6. **Security** (technique §21): tokens only in `SecureStorage`; Android backup excludes it; fresh-install wipe; cleartext only for the local dev host; `env/*.json` ignored.

**Working against the API before staging exists.** Every handoff says "not on staging yet".

- Develop against `FakeNetworkService` fixtures built from the handoff examples (technique §16 part 4).
- When possible, also run the backend locally (`../al-durra-store-backend`, PHP 8.4 + MariaDB) and point `env/dev.json` at its LAN address.
- Phone codes go to the team's Slack channel (or the local log). Ask the backend developer for a code.

---

## 12. Phases

Each phase ends with its checklist passing and a short entry in `docs/LOG.md` (what was built and any decision taken). Commit at the end of each phase, on a branch per phase.

### P0. Foundation (both apps boot to a branded splash)

1. **Create the workspace:**
   - `git init`
   - `.fvmrc` at 3.50.1
   - root `pubspec.yaml` workspace
   - `fvm spawn 3.50.1 create --org com.aldurra --platforms=android,ios` for `apps/client` and `apps/delivery`
   - `packages/durra_core` and `packages/durra_ui`
   - `analysis_options.yaml`, `tool/check.sh`, `.gitignore` (technique §21)
2. **`durra_core`:** technique §3–§8 plus section 4 of this plan. Includes `Paged<T>`, `Money`, the E.164 helper and `AppInfo`. Tests for the error mapper (every status and code) and `Json`.
3. **`durra_ui`:**
   - fonts
   - `ColorManager`, `AppColors`, `AppTheme` (section 5.1, with a contrast test)
   - `AppSize`, typography, `AppMotion`
   - `DurraMark` painter, `DurraLogo`, `DurraLoader`, `DurraRefresh`
   - components from section 5.4
   - **the facet assembly splash** (6.3 A) with goldens
4. **Both apps:** `main.dart`, `App`, `AppGate` with config, the 426 screen and the session; native splash on night; launcher icons from `docs/logo.svg` in the demo repository (mark on night), with `remove_alpha_ios`.
5. **Done when:** both apps launch on Android and iOS simulators into the splash in Arabic and English, light and dark, and the update-required screen works against a fixture.

### P1. Client catalogue

Home, shop and listing with filters and sort, search, brands, the product page (gallery, variants, specs, reviews list), DeviceArt fallback, `DurraImage`, wishlist hearts (guest), DurraRefresh everywhere, skeletons for every screen.

**Done when:** browsing works fully signed out, against fixtures and (if available) the local backend.

### P2. Client cart and accounts

Guest token, the cart with promo and the free-delivery bar, the add-to-cart flight (6.3 D), wishlist screen and burst (6.3 E), sign in, register with code, forgot password (both ways), session restore and forced logout, complete account (`set_phone`).

**Done when:** a guest cart and wishlist survive sign-in (merge), and every code error shows the website's text.

### P3. Client checkout and orders

Checkout (addresses, governorate fees, payment, optional pin), placing the order with the Durra box (6.3 F), confirmation, orders list, order page with the route strip (6.3 G), cancel, reorder sheet, review write and edit.

**Done when:** a full order runs from browsing to confirmation and tracking, and every checkout error code is handled.

### P4. Client account and store pages

Profile, phone and email change, password change and first password, address book, language and theme, sign-in methods and linking, **delete account** (every path), about, branches, FAQ, contact, policies, help sheet.

**Done when:** every website page in section 7.2 has its screen, and the parity table is ticked.

### P5. The delivery app

Sign in, orders with sections and stats, order detail with call and navigate, the swipe steps (6.3 H), photo upload, delivered (6.3 I), couldn't deliver (6.3 J), out for delivery (6.3 K), history, cash and settlements, profile, offline banner, privacy rules.

**Done when:** a full driver flow works end to end against fixtures, including the repeat-on-timeout, `driver.notAssigned` and `delivery.photoRequired` cases, and no customer detail is ever written to disk (test it).

### P6. Push (both apps)

Section 10, behind the flag: token registration, foreground cards, deep links, the driver's cancelled alert and channels.

**Done when:** it works with the flag off (nothing breaks) and, once Firebase exists, end to end on a device.

### P7. Polish and release readiness

- Motion pass on a real mid-range Android phone.
- Gallery review in all variants.
- Accessibility pass.
- Release hardening (technique §22): obfuscation, symbols, signing, the iOS UIScene manifest.
- Store listing screenshots from the gallery.
- A review-account note template (the review customer and review driver are created by staff, per the backend plan; credentials never go in the repository).

---

## 13. Open questions (ask the owner; the defaults are used until answered)

| Q | Question | Default until answered |
|---|---|---|
| Q1 | App IDs and store names. | Section 3 table. |
| Q2 | The Firebase project, so push and Google / Apple sign-in work for real (backend Q-A2). | Built behind `FIREBASE_ENABLED=false`. |
| Q3 | A Google Maps key for the customer's address pin (needs a Google Cloud billing account; the mobile SDKs have no per-load charge). | `MAPS_ENABLED=false`: no pin; addresses without one work. The driver app never needs a key (it opens Maps or Waze). |
| Q4 | Staging API URL and when it's ready (every handoff says "not on staging yet"). | Fixtures + local backend. |
| Q5 | What "Card" payment means for the customer: card on delivery, or an online payment later? The API only records the method. | Shown as the website shows it ("Card"), with no payment screen. |
| Q6 | Onboarding: the website has none. Add three short intro pages after the first splash? | No onboarding: splash → Home, as the website opens straight into the store. |

---

## 14. Rules for whoever builds this

- Follow `docs/FLUTTER-APP-TECHNIQUE.md` without asking about anything it decides. The differences are listed in section 2.
- Never invent an endpoint, field or code. If the handoffs and code don't answer it, write a question file in the backend's `docs/handoffs/`.
- Never copy a colour, size or string by eye: take it from `app.css`, the components or `i18n/*.json`.
- No paid packages or services. Every package added must be free and maintained; note new ones in `docs/LOG.md`.
- Commit at the end of each phase only, on a branch. Never commit `env/*.json`, keys or keystores.
