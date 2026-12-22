# Architecture: OOP and SOLID on the technique's layers

The layering comes from the technique (§0):

```
Widget → Cubit → Repository → NetworkService → Dio
```

This file shows how each SOLID principle maps onto it, so reviews have concrete rules to check.

## S — Single responsibility

| Class | Its one reason to change |
|---|---|
| `XScreen` (widget) | Layout of that screen |
| `XCubit` | That screen's state transitions |
| `XRepository` | How one resource is fetched or stored |
| `XModel.fromJson` | The wire shape of one resource |
| `DioService` | The HTTP mechanics |
| `AppTheme` | The visual system |

- A cubit never formats dates or money. That belongs to `Formatters` and value objects.
- A widget file over ~250 lines splits into private sub-widgets (`_Header`, `_Totals`), each a `StatelessWidget` (not a method returning a widget) so it can be `const` and rebuild alone.

## O — Open/closed

- Extend by adding a type, not by editing a switch spread across files:
  - `sealed class Failure`: a new failure kind is a new subclass, and the compiler lists every `switch` to update.
  - Payment methods, delivery slots and splash choreographies are **strategies** behind an interface.

```dart
abstract interface class LogoChoreography {
  Duration get duration;
  List<PartPose> posesAt(double ms);   // pure → unit-testable
}
final class FacetAssembly implements LogoChoreography { /* parts fly in */ }
final class StrokeDrawOn implements LogoChoreography { /* outline draws, then fills */ }
```

## L — Liskov substitution

- Every implementation of an interface behaves the same from the caller's side:
  - `FixtureNetworkService` (demo/offline/tests) and `DioService` return the same `Result` shapes.
  - Both throw the same exception types, so a cubit cannot tell them apart.
- Fakes in tests implement the interface (`class FakeAuthRepository implements AuthRepository`). Never subclass the real one and override half of it.

## I — Interface segregation

Small interfaces named after what the caller needs:

```dart
abstract interface class TokenReader { Future<String?> read(); }
abstract interface class TokenStore implements TokenReader {
  Future<void> write(String token);
  Future<void> clear();
}
abstract interface class Clock { DateTime now(); }   // makes expiry logic testable
```

The auth interceptor gets a `TokenReader`. Only the session gets the `TokenStore`.

## D — Dependency inversion

- Cubits depend on **abstract** repositories. Repositories depend on `NetworkService`, not Dio.
- `GetIt` is the **composition root**. Only `service_locator.dart`, `main.dart` and `BlocProvider(create:)` read it. Widgets use `context.read`.

```dart
abstract interface class OrdersRepository {
  Future<Result<List<Order>, Failure>> list({int page = 1});
}
final class ApiOrdersRepository extends BaseRepository implements OrdersRepository {
  ApiOrdersRepository(this._net);
  final NetworkService _net;
  @override
  Future<Result<List<Order>, Failure>> list({int page = 1}) =>
      guard(() async => Order.listFrom(await _net.get(ApiConstants.orders, query: {'page': page})));
}
// service_locator.dart
getIt.registerLazySingleton<OrdersRepository>(() => ApiOrdersRepository(getIt()));
```

## OOP practice

- **Encapsulation.** State fields are `final`. Collections leave a class as `List.unmodifiable`. Setters don't exist; `copyWith` does.
- **Value objects** for anything with rules: `Money(minor, currency)`, `PhoneNumber.parse`, `Email`, `LatLng`. They validate once, at the edge, and are `Equatable`.
- **Composition over inheritance** for widgets: wrap (`Reveal(child:)`, `ResponsiveCenter(child:)`) rather than subclass. Inheritance only for true "is-a" (`BaseRepository`, sealed families).
- **Class modifiers** (Dart 3): `final class` for implementations, `interface class` / `abstract interface class` for contracts, `sealed` for closed families, `abstract final class` for static-only holders (`AppMotion`, `ApiConstants`).
- **No god objects.** `AppCubit` holding the user, cart, settings and the theme is four cubits.

## Shared packages (two or more apps)

Use a pub workspace:

```
packages/<p>_core   network, Result/Failure, storage, models shared by every app
packages/<p>_ui     tokens, theme, brand painters, splash, loader, widgets, gallery goldens
packages/<p>_push   (optional) push coordinator
apps/client, apps/driver, …
```

- Apps depend on packages; packages never import an app.
- Each package has its own tests, and `tool/check.sh` runs them all.

## Review checklist

- [ ] No `dio` import outside `core/network`.
- [ ] No `getIt` in a widget's `build`.
- [ ] No `try/catch` in a cubit or a widget.
- [ ] Every repository has an interface, and fakes implement it.
- [ ] No hex outside `color_manager.dart`, and no `Duration(` outside `AppMotion`/timelines.
- [ ] New behaviour came in as a new type or strategy, not as a flag on an old class.
