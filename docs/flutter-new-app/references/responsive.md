# Responsive: phones and tablets, portrait and landscape

The default is that **every orientation is supported on every device.** Locking needs a written reason from the brief. iPad multitasking requires all four orientations unless `UIRequiresFullScreen` is set.

## 1. Window classes (technique §14.12 breakpoints)

```dart
// lib/core/widgets/responsive.dart
abstract final class Breakpoints {
  static const double tablet = 600;      // medium starts
  static const double wide = 900;        // expanded: two panes
  static const double column = 560;      // widest text/form column
  static const double columnWide = 640;  // lists, details, sheets
  static const double shortHeight = 480; // landscape phone
}

enum WindowClass { compact, medium, expanded }

extension ResponsiveContext on BuildContext {
  Size get screen => MediaQuery.sizeOf(this);
  WindowClass get windowClass {
    final w = screen.width;
    return w < Breakpoints.tablet ? WindowClass.compact : w < Breakpoints.wide ? WindowClass.medium : WindowClass.expanded;
  }
  bool get isTablet => screen.shortestSide >= Breakpoints.tablet; // the device, not the window
  bool get isLandscape => screen.width > screen.height;
  bool get isShort => screen.height < Breakpoints.shortHeight;    // landscape phone: ~360–430 dp tall

  /// Horizontal padding that centres a column of [max] width inside a full-width scroll view
  /// (the scrollbar stays at the screen edge).
  double sidePadding([double max = Breakpoints.columnWide, double min = 16]) =>
      math.max(min, (screen.width - max) / 2);
}
```

- **Window, not device.** Split-screen on a tablet is compact. Branch on `windowClass` (the width), except for device facts (`isTablet` decides orientation locks and phone-only features).
- **`MediaQuery.sizeOf` / `paddingOf` / `viewInsetsOf`**, never `MediaQuery.of(context).size`.

## 2. Adaptive shell

| Class | Navigation | Body |
|---|---|---|
| compact | `NavigationBar` (bottom), 3–5 destinations | One column, full width with 16 dp sides |
| medium | `NavigationRail` (icons + labels) | One capped column (`columnWide`), centred |
| expanded | `NavigationRail(extended: true)` or a drawer | **List + detail** two panes where it helps (orders, messages, catalogue); otherwise a capped column |

```dart
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.index, required this.onSelect, required this.destinations, required this.body});
  final int index;
  final ValueChanged<int> onSelect;
  final List<AppDestination> destinations; // icon, selectedIcon, label
  final Widget body;

  @override
  Widget build(BuildContext context) {
    if (context.windowClass == WindowClass.compact) {
      return Scaffold(
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onSelect,
          destinations: [for (final d in destinations) NavigationDestination(icon: d.icon, selectedIcon: d.selectedIcon, label: d.label)],
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Row(children: [
          NavigationRail(
            selectedIndex: index,
            onDestinationSelected: onSelect,
            extended: context.windowClass == WindowClass.expanded,
            labelType: context.windowClass == WindowClass.expanded ? null : NavigationRailLabelType.all,
            destinations: [for (final d in destinations) NavigationRailDestination(icon: d.icon, selectedIcon: d.selectedIcon, label: Text(d.label))],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ]),
      ),
    );
  }
}
```

Keep each tab's state when switching (an `IndexedStack`, or `StatefulShellRoute` if the router has one). Rotating the device must not lose scroll position, form input or the selected tab.

## 3. Layout rules

- **Capped columns.** Forms and text use `Breakpoints.column`; lists, details and sheets use `columnWide`. Centre them by widening the scroll view's own padding (`EdgeInsets.symmetric(horizontal: context.sidePadding())`), not by wrapping it in `Center`, so the scroll and the scrollbar stay full width.
- **Grids adapt by item size, not by device.** Use `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 220, childAspectRatio: …)`. Columns appear as width grows.
- **Components measure themselves.** Use `LayoutBuilder` inside a card to pick a horizontal or vertical arrangement. Never pass the screen width down.
- **Landscape phone (`isShort`):**
  - Everything scrolls, including sign-in, OTP and empty states.
  - Heroes and illustrations shrink or move beside the content (`Row` when `isShort`).
  - Bottom sheets are ≤ 92 % tall and scroll.
  - The splash mark scales with `shortestSide`.
  - Dialogs fit in 360 dp of height.
- **Tablet portrait.** Don't stretch phone layouts edge to edge. Cap them, or use two columns for dashboards (`Wrap` of cards with `maxWidth` each).
- **Safe areas and cutouts.** Apply `SafeArea` per region (app bar and bottom actions), not around the whole app. Landscape notches are on the sides, so `paddingOf(context).left/right` matters there.
- **Keyboard.** `Scaffold(resizeToAvoidBottomInset: true)`. A pinned footer is lifted by `viewInsetsOf(context).bottom`, and the focused field scrolls into view.
- **Text scale.** Clamp at 1.3 (technique §20). Fixed-height rows use `minHeight`, not `height`.
- **Foldables and desktop windows.** Handled by width classes. A hinge (`MediaQuery.displayFeaturesOf`) splits two panes along it when present.
- **Images.** `cacheWidth = (logicalWidth * devicePixelRatio).round()`. Tablet hero images get a larger asset variant (`2.0x`, `3.0x`).

## 4. Orientation policy

- Default: all orientations, phone and tablet.
- If the brief demands **phone portrait only**:
  - In `main()`, after the first frame's size is known: `if (shortestSide < 600) SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);`
  - iOS: `UISupportedInterfaceOrientations` = portrait, while `UISupportedInterfaceOrientations~ipad` keeps all four.
  - Android: no manifest lock, because tablets keep rotating.
- Camera/scan screens can lock temporarily and restore on `dispose`.

## 5. Test matrix (gallery and goldens)

Render every screen at these logical sizes, in every language (RTL included) and in light and dark:

| Name | Size (dp) |
|---|---|
| small phone | 360 × 640 |
| phone | 390 × 844 |
| large phone | 430 × 932 |
| phone landscape | 844 × 390 |
| tablet portrait | 820 × 1180 |
| tablet landscape | 1180 × 820 |
| large tablet / desktop | 1366 × 1024 |

```dart
Future<void> pumpAt(WidgetTester t, Size size, Widget app) async {
  t.view.physicalSize = size * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(app);
  await t.pumpAndSettle();
}
```

Then assert: no overflow exceptions, tap targets ≥ 44 dp (`meetsGuideline(androidTapTargetGuideline)`) and text contrast. Look at the PNGs before handover.
