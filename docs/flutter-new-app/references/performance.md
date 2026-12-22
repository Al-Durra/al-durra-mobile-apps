# Performance: budgets and rules

**Budgets.** Measure them in **profile mode on a mid-range Android** (not the emulator, not an iPhone Pro):

| Metric | Budget |
|---|---|
| Cold start to the first Flutter frame | ≤ 1.2 s |
| Cold start to interactive home (splash included) | ≤ 2.5 s |
| Frame build + raster | < 16 ms (60 Hz), < 8 ms on 120 Hz devices; no jank on scroll |
| Memory on a long list scroll | Flat (no growth after the first screenful of images) |
| Android APK per ABI (release) | ≤ 25 MB for a typical app |

Tools: DevTools (Performance, CPU profiler, Memory, App Size), `fvm flutter run --profile`, `--trace-startup`, `fvm flutter build apk --analyze-size`.

## Startup

- `main()` does the minimum before `runApp`: `WidgetsFlutterBinding.ensureInitialized()`, `easy_localization` init, prefs and the DI registrations (lazy singletons).
- Everything else (remote config, push registration, analytics, cache warm-up) runs **after the first frame** or inside the gate's bootstrap, **in parallel** with the splash (`Future.wait`).
- Don't await the network before showing the splash. Await it before routing, with a timeout, and fall back to the cache.
- Precache the splash/hero images (`precacheImage`) during bootstrap, not on the screen that shows them.

## Build and rebuild

- `const` constructors everywhere they're possible (the lint enforces it).
- Narrow rebuilds: `BlocSelector` / `buildWhen`, and `context.select` for one field. Large screens are split into small `StatelessWidget`s, never helper methods returning widgets.
- No work in `build`: formatting, sorting and filtering happen in the cubit or in memoised getters on the state.
- `MediaQuery.sizeOf` / `paddingOf` / `viewInsetsOf` instead of `.of`, so unrelated inset changes don't rebuild.
- Keys: `ValueKey(item.id)` on list items that can reorder, insert or delete.

## Lists and scrolling

- `ListView.builder` / `SliverList.builder` / `SliverGrid` always for dynamic data. `itemExtent` or `prototypeItem` when rows are fixed-height (that skips layout).
- No `shrinkWrap: true` lists inside scroll views. Compose with `CustomScrollView` and slivers.
- No `IntrinsicHeight` / `IntrinsicWidth` in rows. Avoid `Opacity` around big subtrees (use `FadeTransition` or a colour alpha).
- Pagination is triggered before the end, and requests are de-duplicated (one in flight per page).

## Painting and animation

- Every continuously animating widget (loader, splash, refresh) is wrapped in `RepaintBoundary` and repaints through `CustomPainter(repaint: animation)`, not `setState`.
- Animate transform and opacity only. No `BackdropFilter`, animated `BoxShadow`, animated blur or `ClipPath` on large areas per frame (each forces `saveLayer`).
- Shadows are static and small. Prefer a border or surface step (dark mode uses three surfaces).
- Painters cache their `Path`s (static finals, as in `BrandGeometry`). Don't parse SVG per frame.
- Stop tickers when hidden: `TickerMode` handles off-stage routes, and loaders stop under reduced motion.

## Images and assets

- Network images use `cached_network_image` (free), with `memCacheWidth` / `cacheWidth` = logical width × DPR. A 4000 px photo in a 120 dp tile is a memory leak in disguise.
- Ship assets as WebP (photos) or vector/painter (brand). Provide `2.0x` / `3.0x` variants for raster.
- Icons come from an icon font (`lucide_icons`). Tree-shaking of icon fonts is on in release (the default). Don't break it with non-const `IconData`.
- Fonts: bundle only the weights used. Subset huge CJK/Arabic families if size matters.

## Work off the UI thread

- Large JSON (> ~50 KB) is parsed with `compute()` / `Isolate.run`, and so are image processing, crypto and big sorts.
- Debounce search (300 ms) and drop stale responses (technique §14.10).

## Network

- Use the HTTP cache headers the API sends. ETags save bandwidth on lists.
- Ask for the image sizes the API offers (`?w=`), not originals.
- Batch startup requests and avoid waterfalls (`Future.wait`).

## App size

- `fvm flutter build apk --split-per-abi` for direct APKs. `appbundle` for Play, which splits automatically.
- `--obfuscate --split-debug-info` also shrinks the binary.
- Review `--analyze-size` before release. A package that adds > 2 MB needs a reason.

## Check before release

- [ ] Profile run on a mid-range Android: home scroll, the heaviest list and the splash show no red frames in the DevTools timeline.
- [ ] Startup measured (`--trace-startup`) within budget.
- [ ] Memory flat after scrolling the longest image list twice.
- [ ] `--analyze-size` reviewed, with no unexpected large dependencies.
