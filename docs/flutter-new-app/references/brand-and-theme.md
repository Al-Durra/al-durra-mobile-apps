# Brand and theme: from the client's files to tokens

The client's files are the specification. The job is a faithful translation, not a redesign.

## 1. Intake

1. Collect every source: brand guideline PDF, logo vector, palette, fonts, Figma, journey, website CSS, store screenshots of an existing app.
2. **The order of authority**, when sources disagree:
   1. A written brand guideline.
   2. Figma or design files.
   3. A live website or app.
   4. The requirements text.

   Record every conflict in `docs/BRAND.md` → *Conflicts*, and ask the user once for the whole list, not one question at a time.
3. **Figma.** Read the variables and styles (colour, type, radius, spacing, effects), not eyeballed pixels. Note the frame size the design was drawn at (usually 375 or 390 wide). Spacing scales 1:1 in dp; it is not multiplied by a screen ratio.
4. **A website exists.** Read its CSS variables or Tailwind config for exact hex values, font stacks, radii, shadows and motion timings. Mobile matches the site unless the guideline says otherwise.
5. **Nothing exists.** Say so plainly and propose a neutral theme: one brand seed colour, a free Arabic+Latin font, 12/16/24 radii. Get approval. Then record it in `PROJECT-BRIEF.md`.

## 2. `docs/BRAND.md`: the token table

Every visual value used in code appears here once, with its source:

| Token | Light | Dark | Source |
|---|---|---|---|
| `primary` (fill) | `#0B3D91` | `#0B3D91` | Guideline p.4 "Royal Blue" |
| `brand` (foreground) | `#0B3D91` | `#8FB0FF` | **derived**: the brand blue is 3.1:1 on the dark page, so it is lifted for text (brand value unchanged) |
| `page` / `surface` / `raised` | | | Figma `bg/*` |
| `heading` / `muted` | | | |
| `success` / `warning` / `danger` | | | |
| font family | | | Guideline p.7 (licence: …) |
| radius sm/md/lg/xl | | | Figma `radius/*` |
| spacing scale | | | Figma 4-pt grid |
| elevation / shadow | | | |
| motion timings | | | website `--ease-*` / guideline |

Rules:

- **Exact hex.** Never round, never "close enough". Never shift the hue to fix contrast: derive a separate token and mark it **derived**.
- **Dark mode.** If the guideline has no dark palette, derive one (technique §14.6): three surfaces, off-white text, lifted semantics. Mark each as derived and show it to the user once.
- **Fonts.**
  - Use the brand font files with their licence, if the client owns or gives them.
  - A paid font they can't provide gets the closest free OFL font covering every language in the app. Write the substitution down.
  - One family must cover Latin and Arabic (technique §1). If the brand font has no Arabic, pair it with a matching Arabic family through `fontFamilyFallback`, set in the theme.
- **Icons.** Match the guideline's icon set (outline/filled, stroke width). The default is `lucide_icons` (free) when the brand names none.
- **Imagery and illustration.** Use the client's assets as provided (WebP/SVG). Never draw substitutes that imitate their style.
- **Copy and tone.** Use button labels, empty-state wording and error tone from the journey or requirements files. All of it goes through translations.

## 3. Code layout (technique §14.5–14.6, filled from the table)

```
lib/config/theme/
  color_manager.dart   // raw brand constants — only file with hex literals
  app_colors.dart      // ThemeExtension: per-mode decisions (page, surface, raised, heading, muted, brand, semantic, tint())
  app_text.dart        // text styles from the type scale (sizes, weights, line heights, letter spacing)
  app_size.dart        // spacing, radii, button height (≥ 48), minTouchTarget 44, maxTextScale 1.3
  app_theme.dart       // ThemeData light/dark: every component theme set once
lib/core/brand/
  brand_geometry.dart  // the logo as vector paths (splash-logo-motion.md)
  brand_mark.dart      // painter + widget
  brand_logo.dart      // lock-up (mark + wordmark per language), Hero tag
```

The type scale maps the guideline's names to `TextTheme` slots. Write the mapping in `BRAND.md`:

| Guideline | `TextTheme` | size / weight / height |
|---|---|---|
| H1 | `headlineMedium` | 28 / 700 / 1.25 |
| Body | `bodyMedium` | 15 / 400 / 1.5 |
| Caption | `labelSmall` | 12 / 500 / 1.3 |

Arabic needs ~10 % more line height than Latin. Set `height` per locale in `AppText` when the guideline is Latin-only.

## 4. Fidelity checks (automated)

- **Contrast test.** A unit test walks every text/background pair in `AppColors.light` and `.dark` and requires ≥ 4.5:1 (3:1 for ≥ 24 px or bold ≥ 18.5 px).
- **Token test.** A unit test asserts that `ColorManager` values equal the hexes in `docs/BRAND.md`. This catches "someone tweaked the blue".
- **Gallery screenshots.** A widget test, guarded by an env variable (`UI_GALLERY_OUT=/tmp/gallery fvm flutter test test/gallery_test.dart`), renders each screen at the reference frame size in each language and theme. Compare them side by side with the Figma frames before handover. Differences are bugs unless they are written in *Conflicts*.
- **No hex outside `color_manager.dart`.** Enforce it in review: `grep -rn "Color(0x" lib | grep -v color_manager`.

## 5. Theme wiring rules (from the technique, repeated because they break brand fidelity)

- Theme every button family once. `styleFrom(textStyle:)` drops `fontFamily`, so style the `Text` instead.
- A gradient never fades to `Colors.transparent`; fade to the same colour at alpha 0.
- `colorScheme.primary` is the fill under white labels; `colors.brand` is the foreground on pages.
- Brand-fixed surfaces (splash background, hero) use `ColorManager` directly and do not follow dark mode, unless the guideline says otherwise.
