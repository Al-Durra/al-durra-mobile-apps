# Flutter App Technique

**Version 2.0 · 2026-11-30** · baseline toolchain: Flutter **3.50.1** stable (Dart **3.14.0**),
pinned per project with FVM (§1.1). Changes since 1.0 are in the **Changelog** at the end.

My standard architecture for any new Flutter app: **Cubit + Dio + GetIt + Result/Failure**,
feature-first folders, tolerant JSON parsing, debug-only logger, skeleton loading, and
`easy_localization` with a light/dark Material 3 theme.

Two constants of every project:

- **Bilingual from the first screen:** English is the default locale, Arabic is the second
  and is laid out right-to-left. No screen ships without both (§15).
- **Free services only:** no paid packages, SDKs, APIs, CI or signing services. When
  something would cost money, use the free route and say what the paid one would add.

Copy this file into a new project and follow it top to bottom. Every code block below is
production code lifted from a shipped app — paste it as-is and rename `app_name`.

---

## 0. The rules (short version)

| Concern | Decision | Never |
|---|---|---|
| State | `flutter_bloc` **Cubit** + `equatable` states with `copyWith` | `Bloc` with event classes (overkill), `setState` for data |
| Loading/error | one `BaseStatus` enum on the state | a `bool isLoading` + `String? error` pair per screen |
| HTTP | `NetworkService` interface, `DioService` impl, `NetworkRequest` descriptors | importing `dio` inside a feature |
| Errors | `ServerException` → `Failure` → `Result<T, Failure>` | `try/catch` inside a Cubit or a widget |
| DI | `get_it` singletons for network + long-lived cubits | service locator calls from widgets (use `context.read`) |
| Logging | `MyLogger` (no-op in release) | `print` / `debugPrint` at call sites |
| JSON | every model parses through `Json` helpers | `json['price'] as num` |
| Storage | `CacheStorage` (prefs) for settings, `SecureStorage` for tokens | tokens in SharedPreferences |
| Loading UI | `Skeletonizer` for content, `ButtonSpinner` for buttons | a centred `CircularProgressIndicator` |
| Strings | `easy_localization` + generated `LocaleKeys` | hard-coded user-facing text |
| Toolchain | Flutter pinned per project with FVM (`.fvmrc`) | upgrading or switching the machine's global Flutter |
| Config | `--dart-define-from-file=env/<env>.json` → `AppEnv` | hosts or keys hard-coded or committed |
| Colours | `colorScheme` first, then `context.colors` (`AppColors`) | `brightness == Brightness.dark ? a : b` at call sites |
| Motion | `AppMotion` durations, transform/opacity only | invented durations, `Future.delayed` delays, idle loops |
| Empty vs failed | `EmptyState` for nothing, `LoadFailedState` for a failed load | a failed fetch drawn as an empty list |
| Actions | the button locks while its request runs | a double tap that sends twice |
| Layout | `MediaQuery.sizeOf`, `…Directional` widgets, 44 dp targets | `MediaQuery.of(context).size`, `left:`/`right:` |

The layering is strict and one-directional:

```
Widget  →  Cubit  →  Repository  →  NetworkService  →  Dio
          (state)   (Result)       (exceptions)
```

A widget never sees an exception. A cubit never sees Dio. A repository never sees a widget.

---

## 1. `pubspec.yaml` baseline

```yaml
name: app_name
description: "…"
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.13.0 <4.0.0'   # material_ui needs Dart 3.13 / Flutter 3.47 (§1.4)
  flutter: '>=3.47.0'

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.9

  # State management
  flutter_bloc: ^9.1.2
  equatable: ^2.1.0

  # Networking
  dio: ^5.11.1

  # Dependency injection
  get_it: ^8.3.0

  # Functional result type (Result<Success, Failure>)
  multiple_result: ^5.3.0

  # Localization
  easy_localization: ^3.0.8

  # Local storage
  shared_preferences: ^2.5.6
  flutter_secure_storage: ^9.2.4

  # UI
  material_ui: ^1.11.1      # Material widgets since Flutter 3.47 (§1.4)
  skeletonizer: ^2.1.3

  # Utilities
  intl: ^0.20.3
  connectivity_plus: ^6.1.5
  package_info_plus: ^10.2.2   # the installed version, never a constant (§7.6)

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  bloc_test: ^10.0.1
  mocktail: ^1.0.5
  flutter_launcher_icons: ^0.14.4

flutter:
  uses-material-design: true
  assets:
    - assets/translations/
    - assets/branding/
  fonts:
    - family: AppFont
      fonts:
        - asset: assets/fonts/AppFont.ttf
```

`AppFont` is one bundled family that covers **Latin and Arabic** (free, OFL: Alexandria,
Cairo, Tajawal, IBM Plex Sans Arabic, Noto Sans Arabic). Never leave `fontFamily` null:
that is Roboto on Android, San Francisco on iOS and a stub font under test — three apps.

### Version check (2026-11-30)

Current stable: **Flutter 3.50.1 / Dart 3.14.0** (2026-11-20). Every pin above is the newest
release **within its major**; together they need Flutter ≥ 3.41 (≥ 3.47 with `material_ui`),
hence §1.1. Six packages have a **new major that is not applied**:

| Package | Pinned | New major | What moving would take |
|---|---|---|---|
| `skeletonizer` | 2.1.3 | 3.0.0 | `SkeletonizerConfigData` is no longer a `ThemeExtension` (already provided through `SkeletonizerConfig` here, §1.4); `.light()`/`.dark()` removed — it resolves the shimmer from brightness, pass `brightness:` when the app theme differs from the platform's; `effect:` → `effectResolver:`; `BoneButtonType` values renamed. 3.x is Material-free — the natural partner of `material_ui`. |
| `flutter_secure_storage` | 9.2.4 | 10.x / 11.2.0 | v10 rewrites Android storage and **migrates** v9 data on first read; v11 deletes the old ciphers and `encryptedSharedPreferences`. An app with users ships a v10 release first, then v11 — 9 → 11 directly loses every stored token. A brand-new app may start on `^11.2.0` and drop the `aOptions` line in §7.3 (minSdk 24). |
| `equatable` | 2.1.0 | 3.0.0 | `EquatableMixin` removed (`with Equatable`), no `toString` override, and equality **stops comparing `runtimeType`** — two subclasses with equal `props` become equal. Audit sealed states and `Failure`-like hierarchies first. |
| `get_it` | 8.3.0 | 9.3.0 | Disposal becomes strict LIFO; `strictDisposalOrder:` removed from `reset()`/scopes. Nothing here uses it — bump after a green test run. |
| `connectivity_plus` | 6.1.5 | 7.3.2 | Android: AGP ≥ 8.12.1, Gradle ≥ 8.13, Kotlin 2.2.0 — the same build bump `package_info_plus` 10 already requires, so it costs nothing extra. API unchanged. |
| `cupertino_icons` | 1.0.9 | 2.0.0 | Flutter 3.44 / Dart 3.12 and built on `cupertino_ui`; take it when the app imports `cupertino_ui`. |

### 1.1 Pin Flutter per project — FVM

FVM (free: `dart pub global activate fvm`) gives each project its own Flutter. The machine's
**global Flutter stays exactly as it is** — other projects build against it. So never run
`flutter upgrade`, `flutter channel`, `flutter downgrade` or `fvm global`; a newer Flutter is
tried by pinning it in one project, on a branch.

```bash
fvm install 3.50.1
fvm spawn 3.50.1 create --org com.yourco --platforms=android,ios app_name
cd app_name && fvm use 3.50.1     # writes .fvmrc, links .fvm/, git-ignores .fvm/
```

Commit `.fvmrc`, never `.fvm/`. Every command goes through the pin — `fvm flutter …`,
`fvm dart …` (this file omits the prefix). FVM points VS Code at the pin; in Android Studio
set the Flutter SDK path to `.fvm/flutter_sdk`. An existing project keeps its pin; moving it
is one deliberate change (`fvm use <new>`, `fvm flutter pub upgrade`, `tool/check.sh`, gallery).

### 1.2 Environments — `--dart-define-from-file`

Per-environment values are compile-time defines from `env/<name>.json` (`dev`, `staging`,
`prod`) — never constants in code, never committed. Only `env/example.json` (every key,
placeholder values) is in git: `.gitignore` gets `env/*.json` and `!env/example.json`.

```dart
// config/env/app_env.dart — the only reader of the defines.
class AppEnv {
  AppEnv._();
  static const String name = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
  static const String baseUrl = String.fromEnvironment('API_BASE_URL');
  static bool get isProd => name == 'prod';
  static bool get isConfigured => baseUrl.isNotEmpty; // false → "not configured" screen
}
```

`ConstantManager.baseUrl` is `AppEnv.baseUrl`. Run with
`fvm flutter run --dart-define-from-file=env/dev.json` (VS Code: one `launch.json` entry per
environment, the flag in `toolArgs`). Defines are compiled into the binary and readable by
anyone holding it — **configuration, not secrets** (§21). Add flavors (separate app ids)
only when two environments must be installed side by side.

### 1.3 Lints — `analysis_options.yaml`

```yaml
include: package:flutter_lints/flutter.yaml

analyzer:
  exclude: [lib/**/*.g.dart, build/**]
  language:
    strict-casts: true      # no silent casts from dynamic — that is what `Json` is for

linter:
  rules: # unawaited_futures: a dropped Future is a dropped error
    [prefer_single_quotes, prefer_const_constructors, prefer_final_locals,
     always_declare_return_types, unawaited_futures, cancel_subscriptions,
     close_sinks, directives_ordering]
```

`flutter analyze` treats infos as fatal, so "clean" means zero issues; suppress per line with
`// ignore: rule — why`. One script is the gate, locally and in CI — `tool/check.sh`
(`set -euo pipefail`): `fvm flutter pub get`, `fvm dart run tool/l10n_check.dart` (§15.2),
`fvm dart format --output=none --set-exit-if-changed lib test tool`, `fvm flutter analyze`,
`fvm flutter test`.

### 1.4 Material is a package since Flutter 3.47

From 3.47 Material ships as the `material_ui` package and Cupertino as `cupertino_ui`, as an opt-in.
Since **3.50** the in-SDK `package:flutter/material.dart` and `cupertino.dart` are **formally
deprecated** ([migration guide](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui)).
The API is the same and only the import changes. On 3.50.1 every old import is a fatal analyzer info.

- Import `package:material_ui/material_ui.dart` (`widgets`, `foundation`, `services` stay in
  the SDK). Every `Theme`, `MaterialApp` and `Icons` in this file means the `material_ui` one.
  Migrate a project with `fvm dart fix --apply --code=migrate_design_widgets`.
- Material localizations come from `material_ui`: add `...GlobalMaterialLocalizations.delegates`.
- A dependency still on the old import reads the **old** `Theme` (it sees defaults), and its
  `ThemeExtension`s don't fit the new `ThemeData.extensions`. On 2026-11-30 that is
  `easy_localization` 3.0.8 and `skeletonizer` 2.x — so `MaterialApp.builder` (§11) wraps the
  app in `MaterialUiCompatibilityBridge`, and skeleton colours go in through the
  `SkeletonizerConfig` widget (works on 2.x, the only way on 3.x).
- A project pinned below 3.47 keeps `flutter/material.dart` and drops `material_ui`.

---

## 2. Folder structure

Feature-first inside `lib/src`. Anything shared by two or more features moves to `core/`.

```
lib/
  main.dart
  src/
    app/                    root widget + flow gate + splash
      app.dart              MaterialApp, MultiBlocProvider, theme, locale
      app_gate.dart         decides which top-level screen to show
      splash_screen.dart
    config/
      env/app_env.dart           the only reader of --dart-define values (§1.2)
      res/
        constants_manager.dart   timeouts, storage keys, magic numbers
        color_manager.dart       raw brand colours
        values_manager.dart      AppSize: spacing / radii / heights
      theme/app_theme.dart       light + dark ThemeData
      theme/app_colors.dart      AppColors ThemeExtension — per-mode decisions (§14.6)
      language/                  generated locale_keys.g.dart
      branding/app_logo.dart
    core/
      di/service_locator.dart
      error/
        exceptions.dart          ServerException hierarchy (thrown)
        failure.dart             Failure hierarchy (returned) + mapper
      helpers/
        my_logger.dart
        cache_service.dart       SharedPreferences facade
        secure_storage.dart      encrypted storage facade
        json_parse.dart          tolerant JSON readers
        amount_input.dart        Arabic-digit-safe amount parsing + formatter (§14.11)
        app_info.dart            installed version via package_info_plus (§7.6)
        client_identity.dart     headers naming the client on every request (§5.7)
      navigation/navigator.dart  context-free navigation
      network/
        network_service.dart     abstract interface
        network_request.dart     request descriptor
        network_extensions.dart  form-data / multipart helpers
        dio_service.dart         the only file that imports dio
        api_constants.dart       every endpoint, one place
        configuration_interceptor.dart
        log_interceptor.dart
      shared/
        base_state.dart          BaseStatus enum + extension
        repository/base_repository.dart
        cubits/                  app-lifetime cubits (user, settings)
        models/                  models used by more than one feature
      widgets/                   ButtonSpinner, skeletons, snackbars, motion, empty_state,
                                 sheet_scaffold, confirm_dialog, responsive
    features/
      <feature>/
        data/
          models/                *_model.dart
          repositories/          *_repository.dart
        domain/                  pure logic (calculators, resolvers) — optional
        cubit/
          <feature>_cubit.dart
          <feature>_state.dart   `part of` the cubit
        presentation/            screens + widgets
test/
  support/                       pumpApp, fake NetworkService, JSON fixtures (§16)
  tool/ui_gallery_test.dart      renders screens to PNG (§16)
  core/
  features/<feature>/
env/                             define files — only example.json committed (§1.2)
tool/                            check.sh, l10n_check.dart
```

**`domain/` is optional.** Add it only when a feature has real logic worth unit-testing
without Flutter (money maths, reconciliation rules, validators). Plain CRUD features go
straight `data → cubit → presentation`.

---

## 3. Core: state status

`lib/src/core/shared/base_state.dart` — every state field that can load uses this instead
of its own booleans.

```dart
enum BaseStatus { initial, loading, success, error, empty }

extension BaseStatusX on BaseStatus {
  bool get isInitial => this == BaseStatus.initial;
  bool get isLoading => this == BaseStatus.loading;
  bool get isSuccess => this == BaseStatus.success;
  bool get isError   => this == BaseStatus.error;
  bool get isEmpty   => this == BaseStatus.empty;

  T when<T>({
    required T Function() initial,
    required T Function() loading,
    required T Function() success,
    required T Function() error,
    T Function()? empty,
  }) {
    switch (this) {
      case BaseStatus.initial: return initial();
      case BaseStatus.loading: return loading();
      case BaseStatus.success: return success();
      case BaseStatus.error:   return error();
      case BaseStatus.empty:   return (empty ?? success)();
    }
  }
}
```

A state with two independent async operations carries **two** statuses (`searchStatus`,
`saveStatus`) — never one shared flag, or saving blanks the list.

---

## 4. Core: errors

Two parallel hierarchies. Exceptions are **thrown** by the network layer; failures are
**returned** to cubits. The boundary between them is `BaseRepository.guard`.

`core/error/exceptions.dart`:

```dart
class ServerException implements Exception {
  final String message;
  const ServerException(this.message);
}

class BadRequestException          extends ServerException { const BadRequestException(super.message); }
class UnauthorizedException        extends ServerException { const UnauthorizedException(super.message); }
class ForbiddenException           extends ServerException { const ForbiddenException(super.message); }
class NotFoundException            extends ServerException { const NotFoundException(super.message); }
class ConflictException            extends ServerException { const ConflictException(super.message); }
class InternalServerErrorException extends ServerException { const InternalServerErrorException(super.message); }
class NoInternetConnectionException extends ServerException { const NoInternetConnectionException(super.message); }
```

`core/error/failure.dart`:

```dart
import 'exceptions.dart';

abstract class Failure {
  final String message;
  const Failure(this.message);
}

class ServerFailure       extends Failure { const ServerFailure(super.message); }
class BadRequestFailure   extends Failure { const BadRequestFailure(super.message); }
class UnauthorizedFailure extends Failure { const UnauthorizedFailure(super.message); }
class ForbiddenFailure    extends Failure { const ForbiddenFailure(super.message); }
class NotFoundFailure     extends Failure { const NotFoundFailure(super.message); }
class ConflictFailure     extends Failure { const ConflictFailure(super.message); }
class NoInternetFailure   extends Failure { const NoInternetFailure(super.message); }

Failure mapExceptionToFailure(Object error) {
  if (error is NoInternetConnectionException) return NoInternetFailure(error.message);
  if (error is BadRequestException)   return BadRequestFailure(error.message);
  if (error is UnauthorizedException) return UnauthorizedFailure(error.message);
  if (error is ForbiddenException)    return ForbiddenFailure(error.message);
  if (error is NotFoundException)     return NotFoundFailure(error.message);
  if (error is ConflictException)     return ConflictFailure(error.message);
  if (error is ServerException)       return ServerFailure(error.message);
  return ServerFailure(error.toString());
}
```

Why two hierarchies instead of one: the exception type is an HTTP fact, the failure type is
a UI decision. The UI branches on `UnauthorizedFailure` to send the user to login without
ever importing anything HTTP-shaped, and the mapper is the single place a new status code
is handled.

When the API returns machine codes beside its sentence (`{"code": "ALREADY_PAID",
"message": "…"}`), add `final String? code` to both `ServerException` and `Failure`, fill it
in `_handleError`, and **branch on the code, never on the sentence** — the sentence is
localized server-side and changes; the code is the contract. Show the sentence verbatim.

---

## 5. Core: network

### 5.1 The interface — features depend on this, not on Dio

```dart
// core/network/network_service.dart
import 'network_request.dart';

abstract interface class NetworkService {
  Future<Model> callApi<Model>(
    NetworkRequest networkRequest, {
    Model Function(dynamic json)? mapper,
  });

  void setToken(String token);
  void removeToken();
  void setBaseUrl(String baseUrl);
  String get baseUrl;
}
```

`setBaseUrl` is on the interface even for a fixed-host app: it costs nothing and it is what
lets you point at staging, or at a runtime-discovered server, without touching DI.

### 5.2 The request descriptor

```dart
// core/network/network_request.dart
import 'package:dio/dio.dart';

enum RequestMethod { get, post, put, delete, patch }

class NetworkRequest<GenericModel> {
  final String path;
  final RequestMethod method;
  final Map<String, dynamic>? body;
  final Map<String, dynamic>? queryParameters;
  final Map<String, dynamic>? headers;
  bool isFormData;
  final ProgressCallback? onSendProgress;
  final ProgressCallback? onReceiveProgress;

  NetworkRequest({
    required this.method,
    required this.path,
    this.body,
    this.queryParameters,
    this.isFormData = false,
    this.onSendProgress,
    this.headers,
    this.onReceiveProgress,
  });

  NetworkRequest copyWith({
    String? path,
    RequestMethod? method,
    Map<String, dynamic>? body,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    bool? isFormData,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) {
    return NetworkRequest(
      path: path ?? this.path,
      method: method ?? this.method,
      body: body ?? this.body,
      headers: headers ?? this.headers,
      queryParameters: queryParameters ?? this.queryParameters,
      isFormData: isFormData ?? this.isFormData,
      onSendProgress: onSendProgress ?? this.onSendProgress,
      onReceiveProgress: onReceiveProgress ?? this.onReceiveProgress,
    );
  }
}
```

A repository describes **what** to call; `DioService` decides **how**. That indirection is
what makes repositories testable with a mock `NetworkService` and no HTTP mocking library.

### 5.3 Extensions — automatic multipart

```dart
// core/network/network_extensions.dart
import 'dart:io';
import 'package:dio/dio.dart';
import 'network_request.dart';

extension NetworkRequestExtension on NetworkRequest {
  bool get _canBeConvertedToFormData =>
      hasBodyAndProgress() && body != null && body!.entries.isNotEmpty;

  bool hasBodyAndProgress() =>
      method == RequestMethod.post ||
      method == RequestMethod.put ||
      method == RequestMethod.patch ||
      method == RequestMethod.delete;

  String asString() => method.toString().split('.').last.toUpperCase();

  /// Any `File` / `List<File>` in the body flips the request to multipart.
  Future<void> prepareRequestData() async {
    if (_canBeConvertedToFormData) {
      final entries = body!.entries.toList();
      for (var i = 0; i < entries.length; i++) {
        final value = entries[i].value;
        if (value is File) {
          isFormData = true;
          body![entries[i].key] = value.toMultiPart();
        } else if (value is List<File>) {
          isFormData = true;
          body![entries[i].key] = value.toMultiPart();
        }
      }
    }
  }
}

extension MultiPartFileConverter on File {
  MultipartFile toMultiPart() =>
      MultipartFile.fromFileSync(path, contentType: getTypeOfFile());
}

extension MultiPartFileListConverter on List<File> {
  List<MultipartFile> toMultiPart() => [for (final f in this) f.toMultiPart()];
}

extension MediaTypeHelper on File {
  DioMediaType getTypeOfFile() {
    switch (path.split('.').last.toLowerCase()) {
      case 'jpg':
      case 'jpeg': return DioMediaType('image', 'jpeg');
      case 'png':  return DioMediaType('image', 'png');
      case 'gif':  return DioMediaType('image', 'gif');
      case 'webp': return DioMediaType('image', 'webp');
      case 'pdf':  return DioMediaType('application', 'pdf');
      default:     return DioMediaType('application', 'octet-stream');
    }
  }
}
```

Upload becomes `body: {'avatar': File(path)}` — no `FormData` at the call site.

### 5.4 `DioService` — the only file importing Dio

```dart
// core/network/dio_service.dart
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../config/language/locale_keys.g.dart';
import '../../config/res/constants_manager.dart';
import '../error/exceptions.dart';
import 'configuration_interceptor.dart';
import 'log_interceptor.dart';
import 'network_extensions.dart';
import 'network_request.dart';
import 'network_service.dart';

class DioService implements NetworkService {
  late final Dio _dio;

  DioService({String? baseUrl}) {
    _dio = Dio()
      ..options.contentType = Headers.jsonContentType
      ..options.baseUrl = baseUrl ?? ConstantManager.baseUrl
      ..options.connectTimeout =
          const Duration(seconds: ConstantManager.connectTimeoutDuration)
      ..options.receiveTimeout =
          const Duration(seconds: ConstantManager.receiveTimeoutDuration)
      ..options.responseType = ResponseType.json
      ..interceptors.add(ConfigurationInterceptor());
    if (kDebugMode) _dio.interceptors.add(LoggerInterceptor());
  }

  /// Exposed for streaming use cases (SSE / download) that need the raw client.
  Dio get raw => _dio;

  @override
  String get baseUrl => _dio.options.baseUrl;

  @override
  void setBaseUrl(String baseUrl) => _dio.options.baseUrl = baseUrl;

  @override
  void setToken(String token) =>
      _dio.options.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';

  @override
  void removeToken() =>
      _dio.options.headers.remove(HttpHeaders.authorizationHeader);

  @override
  Future<Model> callApi<Model>(
    NetworkRequest networkRequest, {
    Model Function(dynamic json)? mapper,
  }) async {
    try {
      await networkRequest.prepareRequestData();
      final response = await _dio.request(
        networkRequest.path,
        data: networkRequest.hasBodyAndProgress()
            ? (networkRequest.isFormData
                ? FormData.fromMap(networkRequest.body!)
                : networkRequest.body)
            : networkRequest.body,
        queryParameters: networkRequest.queryParameters,
        onSendProgress: networkRequest.hasBodyAndProgress()
            ? networkRequest.onSendProgress
            : null,
        onReceiveProgress: networkRequest.hasBodyAndProgress()
            ? networkRequest.onReceiveProgress
            : null,
        options: Options(
          method: networkRequest.asString(),
          headers: networkRequest.headers,
        ),
      );
      return mapper != null ? mapper(response.data) : response.data as Model;
    } on DioException catch (e) {
      return _handleError(e);
    }
  }

  /// `Never` — the analyzer then proves every branch throws.
  Never _handleError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        throw NoInternetConnectionException(LocaleKeys.checkInternet);
      case DioExceptionType.badResponse:
        final data = error.response?.data;
        // Prefer the server's own message — it is already user-facing and
        // localized; the generic key is only the fallback.
        final msg = (data is Map && data['message'] != null)
            ? data['message'].toString()
            : null;
        switch (error.response?.statusCode) {
          case HttpStatus.badRequest:
            throw BadRequestException(msg ?? LocaleKeys.badRequest);
          case HttpStatus.unauthorized:
            throw UnauthorizedException(msg ?? LocaleKeys.unauthorized);
          case HttpStatus.forbidden:
            throw ForbiddenException(msg ?? LocaleKeys.forbidden);
          case HttpStatus.notFound:
            throw NotFoundException(msg ?? LocaleKeys.notFound);
          case HttpStatus.conflict:
            throw ConflictException(msg ?? LocaleKeys.serverError);
          case HttpStatus.internalServerError:
            throw InternalServerErrorException(msg ?? LocaleKeys.serverError);
          default:
            throw ServerException(msg ?? LocaleKeys.serverError);
        }
      case DioExceptionType.cancel:
        throw ServerException(LocaleKeys.requestCancelled);
      case DioExceptionType.unknown:
      default:
        throw ServerException(LocaleKeys.exceptionError);
    }
  }
}
```

### 5.5 Interceptors

**Configuration** — headers on the way out, global auth handling on the way back:

```dart
// core/network/configuration_interceptor.dart
class ConfigurationInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final lang = CacheStorage.read(ConstantManager.localeKey) as String? ?? 'en';
    options.headers['lang'] = lang;
    options.headers['Accept'] = 'application/json';
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // A 401 anywhere means the token was rejected → one clean forced logout.
    // UserCubit ignores it when nobody is logged in (e.g. a failed login call).
    if (err.response?.statusCode == HttpStatus.unauthorized) {
      if (GetIt.I.isRegistered<UserCubit>()) {
        GetIt.I<UserCubit>().handleUnauthorized();
      }
    }
    handler.next(err);
  }
}
```

**Logger** — registered only in `kDebugMode`, ANSI-coloured:

```dart
// core/network/log_interceptor.dart
class _Ansi {
  static const reset = '\x1B[0m';
  static const red = '\x1B[31m';
  static const green = '\x1B[32m';
  static const yellow = '\x1B[33m';
  static const cyan = '\x1B[36m';
}

class LoggerInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions o, RequestInterceptorHandler handler) {
    MyLogger.log('${_Ansi.cyan}→ ${o.method} ${_fullPath(o)}${_Ansi.reset}');
    if (o.data != null) {
      MyLogger.log('${_Ansi.cyan}  body: ${_pretty(o.data)}${_Ansi.reset}');
    }
    handler.next(o);
  }

  @override
  void onResponse(Response r, ResponseInterceptorHandler handler) {
    MyLogger.log('${_Ansi.green}← ${r.statusCode} '
        '${_fullPath(r.requestOptions)}${_Ansi.reset}');
    handler.next(r);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final o = err.requestOptions;
    MyLogger.log('${_Ansi.red}✕ ${err.response?.statusCode} '
        '${o.method} ${_fullPath(o)}${_Ansi.reset}');
    MyLogger.log('${_Ansi.yellow}  ${err.message} | '
        '${_pretty(err.response?.data)}${_Ansi.reset}');
    handler.next(err);
  }

  String _fullPath(RequestOptions o) {
    final q = o.queryParameters.isEmpty
        ? ''
        : '?${o.queryParameters.entries.map((e) => '${e.key}=${e.value}').join('&')}';
    return '${o.baseUrl}${o.path}$q';
  }

  String _pretty(dynamic data) {
    try {
      return const JsonEncoder.withIndent('  ').convert(data);
    } catch (_) {
      return '$data';
    }
  }
}
```

### 5.6 `ApiConstants` — every endpoint in one file

Constants for static paths, **functions** for parameterised ones. No string interpolation
of URLs at call sites, ever.

```dart
class ApiConstants {
  ApiConstants._();

  // ── Auth ───────────────────────────────
  static const String login  = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me     = '/auth/me';

  // ── Resource ───────────────────────────
  static const String items = '/items';
  static String itemById(int id) => '/items/$id';

  static String search({String? q, int? page}) {
    final params = <String>[];
    // Encoded: an Arabic name, `&`, `+` (phone numbers) or `#` must arrive as typed.
    if (q != null && q.isNotEmpty) params.add('q=${Uri.encodeQueryComponent(q)}');
    if (page != null) params.add('page=$page');
    return '/items${params.isNotEmpty ? '?${params.join('&')}' : ''}';
  }
}
```

Anything user-typed in a path or query is `Uri.encodeQueryComponent`-ed (or passed as
`queryParameters`, which Dio encodes). Unencoded, `fish & chips` reaches the server as `fish `.

### 5.7 Client identity — every request names its sender

```dart
// core/helpers/client_identity.dart
class ClientIdentity {
  ClientIdentity._();
  static Map<String, String> get headers => {
        'X-Client': 'mobile',                  // 'desktop' on §23 targets
        'X-App-Version': ?AppInfo.wireVersion, // left off while unknown (§7.6)
      };
}
```

`options.headers.addAll(ClientIdentity.headers)` in `ConfigurationInterceptor.onRequest` —
and on **every** other `Dio` the app builds (health probe, update check): a header on three
clients of four is a server log that guesses on the rest. The **actor** is never a header
or a `user_id` in the body — it is the token.

---

## 6. Core: the repository base

This is the seam where exceptions become results. It is the **only** `try/catch` in the
data path.

```dart
// core/shared/repository/base_repository.dart
import 'package:get_it/get_it.dart';
import 'package:multiple_result/multiple_result.dart';

import '../../error/failure.dart';
import '../../helpers/my_logger.dart';
import '../../network/network_request.dart';
import '../../network/network_service.dart';

abstract class BaseRepository {
  NetworkService get network => GetIt.I<NetworkService>();

  Future<Result<T, Failure>> guard<T>(
    NetworkRequest request, {
    required T Function(dynamic json) mapper,
  }) async {
    try {
      final data = await network.callApi<dynamic>(request);
      return Success(mapper(data));
    } catch (e, s) {
      MyLogger.error('Repository error on ${request.path}: $e', s);
      return Error(mapExceptionToFailure(e));
    }
  }
}
```

The `mapper` runs **inside** the guard on purpose: a malformed payload is a failure the same
as a 500, not an uncaught crash in the cubit.

A concrete repository is then pure declaration — no error handling, no state:

```dart
// features/item/data/repositories/item_repository.dart
class ItemRepository extends BaseRepository {
  Future<Result<List<ItemModel>, Failure>> search({
    required String query,
    int page = 1,
  }) {
    return guard(
      NetworkRequest(
        method: RequestMethod.get,
        path: ApiConstants.search(q: query, page: page),
      ),
      mapper: (json) {
        // Backends disagree on envelopes: root list, or {data: []}.
        final list = json is List
            ? json
            : (json is Map ? (json['data'] ?? json['items'] ?? []) : []);
        return (list as List)
            .whereType<Map>()
            .map((e) => ItemModel.fromJson(e.cast<String, dynamic>()))
            .toList();
      },
    );
  }

  Future<Result<ItemModel, Failure>> create({
    required String name,
    required double price,
  }) {
    return guard(
      NetworkRequest(
        method: RequestMethod.post,
        path: ApiConstants.items,
        body: {'name': name, 'price': price},
      ),
      mapper: (json) {
        final map = (json is Map && json['data'] is Map)
            ? (json['data'] as Map).cast<String, dynamic>()
            : (json as Map).cast<String, dynamic>();
        return ItemModel.fromJson(map);
      },
    );
  }

  Future<Result<bool, Failure>> delete(int id) {
    return guard(
      NetworkRequest(method: RequestMethod.delete, path: ApiConstants.itemById(id)),
      mapper: (_) => true,
    );
  }
}
```

**Repositories are constructed on demand** (`ItemRepository()`), not registered in GetIt —
they hold no state and reach the network through `GetIt.I<NetworkService>()` in the base.

---

## 7. Core: helpers

### 7.1 Logger — call sites never touch `print`

```dart
// core/helpers/my_logger.dart
import 'package:flutter/foundation.dart';

class MyLogger {
  MyLogger._();

  static void log(Object? message)     { if (kDebugMode) debugPrint('$message'); }
  static void info(Object? message)    { if (kDebugMode) debugPrint('ℹ️  $message'); }
  static void warning(Object? message) { if (kDebugMode) debugPrint('⚠️  $message'); }

  static void error(Object? message, [StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('⛔  $message');
      if (stackTrace != null) debugPrint('$stackTrace');
    }
  }

  /// Boxed key/value block for tracing a request / response / failure.
  ///
  /// ```
  /// 🔎 ┌─ Login · request ─────────────────────────────
  ///    │ endpoint : POST /auth/login
  ///    │ token    : ABCD•••WXYZ (20)
  ///    └────────────────────────────────────────────────
  /// ```
  static void pretty(String title, Map<String, Object?> fields,
      {String emoji = '🔎'}) {
    if (!kDebugMode) return;
    const width = 50;
    final keyWidth =
        fields.keys.fold<int>(0, (max, k) => k.length > max ? k.length : max);
    final header = ' $title ';
    final pad = width - header.length;
    final buffer = StringBuffer()
      ..writeln('$emoji ┌─$header${'─' * (pad > 0 ? pad : 0)}');
    fields.forEach((k, v) => buffer.writeln('   │ ${k.padRight(keyWidth)} : ${v ?? '—'}'));
    buffer.write('   └${'─' * (width + 1)}');
    debugPrint(buffer.toString());
  }

  /// Masks the middle of a secret so it is safe to log.
  static String redact(String? value, {int keep = 4}) {
    if (value == null || value.isEmpty) return '—';
    if (value.length <= keep * 2) return '${value[0]}${'•' * (value.length - 1)}';
    return '${value.substring(0, keep)}•••'
        '${value.substring(value.length - keep)} (${value.length})';
  }
}
```

Every method is a **no-op in release** — so logging calls can be left in place permanently
instead of being added and deleted around each bug. `pretty` does no masking of its own:
always pass secrets through `redact` first.

### 7.2 Cache (SharedPreferences) — synchronous reads

```dart
// core/helpers/cache_service.dart
class CacheStorage {
  CacheStorage._();

  static SharedPreferences? _prefs;

  static Future<void> init() async => _prefs ??= await SharedPreferences.getInstance();

  static SharedPreferences get _instance {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('CacheStorage.init() must be awaited before use.');
    }
    return prefs;
  }

  static Object? read(String key) => _instance.get(key);

  static Future<bool> write(String key, Object value) {
    if (value is String)       return _instance.setString(key, value);
    if (value is bool)         return _instance.setBool(key, value);
    if (value is int)          return _instance.setInt(key, value);
    if (value is double)       return _instance.setDouble(key, value);
    if (value is List<String>) return _instance.setStringList(key, value);
    return _instance.setString(key, value.toString());
  }

  static Future<bool> delete(String key) => _instance.remove(key);
  static bool contains(String key) => _instance.containsKey(key);
}
```

`init()` is awaited once in `main()`. Everything after that reads synchronously, which is
what lets an interceptor read the locale and a state be built with `fromCache()` in its
constructor — no `FutureBuilder` around the theme.

### 7.3 Secure storage — tokens only

```dart
// core/helpers/secure_storage.dart
class SecureStorage {
  SecureStorage._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static Future<String?> read(String key)  => _storage.read(key: key);
  static Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
  static Future<void> delete(String key)   => _storage.delete(key: key);
  static Future<void> deleteAll()          => _storage.deleteAll();
}
```

Split rule: **secure** = token, refresh token, licence, device secret. **Cache** = theme,
locale, last-used ids, feature flags.

### 7.4 Tolerant JSON — `Json`

Real backends are loose about types: booleans arrive as `1`/`0`, decimals arrive quoted
(`"7.00"`), and the same field is `unit_price` on one endpoint and `unitPrice` on the next.
`json['price'] as num?` fails two ways — `null` (a price rendered `0.00`) or a throw
mid-`map` that drops the whole list. Route every model through this:

```dart
// core/helpers/json_parse.dart
class Json {
  const Json._();

  static num? _num(dynamic value) {
    if (value is num) return value;
    if (value is bool) return value ? 1 : 0;
    if (value is String) {
      final t = value.trim();
      if (t.isEmpty) return null;
      return num.tryParse(t);
    }
    return null;
  }

  static num? _pickNum(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final parsed = _num(json[key]);
      if (parsed != null) return parsed;
    }
    return null;
  }

  static double? doubleOrNull(dynamic value) => _num(value)?.toDouble();
  static int? intOrNull(dynamic value) => _num(value)?.toInt();

  /// A money amount under any of [keys], defaulting to 0.
  static double money(Map<String, dynamic> json, List<String> keys) =>
      _pickNum(json, keys)?.toDouble() ?? 0;

  /// An id/count under any of [keys], or null when absent.
  static int? integer(Map<String, dynamic> json, List<String> keys) =>
      _pickNum(json, keys)?.toInt();

  /// `1`, `"1"`, `"true"`, `true` → true; anything else (incl. absent) → false.
  static bool boolean(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;
      if (value is bool) return value;
      if (value is num) return value != 0;
      if (value is String) {
        final s = value.trim().toLowerCase();
        if (s.isEmpty) continue;
        return s == '1' || s == 'true' || s == 'yes';
      }
    }
    return false;
  }

  /// The first non-empty string under [keys], or null.
  static String? text(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;
      final s = value.toString().trim();
      if (s.isNotEmpty) return s;
    }
    return null;
  }

  /// Key spellings a unit price turns up under across an API.
  static const priceKeys = [
    'price', 'unitPrice', 'unit_price', 'basePrice', 'base_price',
    'salePrice', 'sale_price', 'defaultPrice', 'default_price',
  ];
}
```

When a new spelling appears, it costs **one entry in a key list** instead of a field-by-field
bug hunt.

### 7.5 Context-free navigation

```dart
// core/navigation/navigator.dart
class Go {
  Go._();

  static final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();

  static NavigatorState get _nav => key.currentState!;
  static BuildContext? get context => key.currentContext;

  static Future<T?> to<T>(Widget page) =>
      _nav.push<T>(MaterialPageRoute(builder: (_) => page));

  static Future<T?> off<T>(Widget page) =>
      _nav.pushReplacement(MaterialPageRoute<T>(builder: (_) => page));

  static Future<T?> offAll<T>(Widget page) => _nav.pushAndRemoveUntil<T>(
        MaterialPageRoute(builder: (_) => page),
        (route) => false,
      );

  static void back<T>([T? result]) {
    if (_nav.canPop()) _nav.pop(result);
  }
}
```

Wire it with `navigatorKey: Go.key` on `MaterialApp`. This is what lets a cubit or an
interceptor navigate and show a snackbar — e.g. forced logout on 401 — with no context.

### 7.6 App version — asked of the platform, never a constant

The release pipeline sets the version (`--build-name` / `--build-number`), which overrides
`pubspec.yaml`, so a Dart constant cannot follow it — one such constant read `1.0.0` on
every build an app ever shipped. Unknown stays unknown: nothing prints or sends a guess.

```dart
// core/helpers/app_info.dart
class AppInfo {
  AppInfo._();
  static String? version;   // `1.2.0`, null while unknown
  static String? build;     // `17`

  /// `1.2.0+17` for the request header (§5.7); screens print `v1.2.0 (17)`.
  static String? get wireVersion =>
      version == null ? null : (build == null ? version : '$version+$build');

  /// Once in `main()`; never throws — the app is correct without it.
  static Future<void> load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      String? clean(String s) => s.trim().isEmpty ? null : s.trim();
      version = clean(info.version);
      build = clean(info.buildNumber);
    } catch (e) {
      MyLogger.warning('AppInfo unavailable: $e');
    }
  }
}
```

---

## 8. Core: models

`Equatable`, `const` constructor, `fromJson` factory, an `initial()` factory when the model
has a "nothing yet" state, `toJson` only if you actually send it.

```dart
class ItemModel extends Equatable {
  final int id;
  final String name;
  final double price;
  final bool isActive;

  const ItemModel({
    required this.id,
    required this.name,
    required this.price,
    required this.isActive,
  });

  factory ItemModel.initial() =>
      const ItemModel(id: 0, name: '', price: 0, isActive: false);

  factory ItemModel.fromJson(Map<String, dynamic> json) => ItemModel(
        id: Json.integer(json, ['id', 'itemId', 'item_id']) ?? 0,
        name: Json.text(json, ['name', 'title']) ?? '',
        price: Json.money(json, Json.priceKeys),
        isActive: Json.boolean(json, ['isActive', 'is_active', 'active']),
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'price': price, 'is_active': isActive};

  ItemModel copyWith({int? id, String? name, double? price, bool? isActive}) =>
      ItemModel(
        id: id ?? this.id,
        name: name ?? this.name,
        price: price ?? this.price,
        isActive: isActive ?? this.isActive,
      );

  @override
  List<Object?> get props => [id, name, price, isActive];
}
```

Domain helpers (`can()`, `isAllowed()`, computed getters) belong **on the model**, not in
the widget — that keeps permission logic testable and identical everywhere.

No `json_serializable` / `build_runner`: hand-written `fromJson` through `Json` handles the
messy real-world shapes generated code cannot, and there is no codegen step to forget.

---

## 9. State: Cubits

### 9.1 The state — `part of` the cubit file

```dart
// features/item/cubit/item_state.dart
part of 'item_cubit.dart';

class ItemState extends Equatable {
  final BaseStatus listStatus;
  final List<ItemModel> items;
  final BaseStatus saveStatus;
  final ItemModel? savedItem;
  final String? errorMessage;

  const ItemState({
    this.listStatus = BaseStatus.initial,
    this.items = const [],
    this.saveStatus = BaseStatus.initial,
    this.savedItem,
    this.errorMessage,
  });

  ItemState copyWith({
    BaseStatus? listStatus,
    List<ItemModel>? items,
    BaseStatus? saveStatus,
    ItemModel? savedItem,
    String? errorMessage,
  }) {
    return ItemState(
      listStatus: listStatus ?? this.listStatus,
      items: items ?? this.items,
      saveStatus: saveStatus ?? this.saveStatus,
      savedItem: savedItem ?? this.savedItem,
      // Deliberately NOT `?? this.errorMessage` — omitting it clears the error,
      // so a stale message can't survive into the next attempt.
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props =>
      [listStatus, items, saveStatus, savedItem, errorMessage];
}
```

That `errorMessage` line is the one deliberate asymmetry in `copyWith` and it matters: with
`?? this.errorMessage`, a failed request's message reappears under the next success.

### 9.2 The cubit

```dart
// features/item/cubit/item_cubit.dart
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/shared/base_state.dart';
import '../data/models/item_model.dart';
import '../data/repositories/item_repository.dart';

part 'item_state.dart';

class ItemCubit extends Cubit<ItemState> {
  /// Repository is injectable so tests pass a mock; production uses the default.
  ItemCubit({ItemRepository? repository})
      : _repo = repository ?? ItemRepository(),
        super(const ItemState());

  final ItemRepository _repo;

  /// Emits are guarded: async callbacks can land after the cubit is closed.
  @override
  void emit(ItemState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({String query = ''}) async {
    emit(state.copyWith(listStatus: BaseStatus.loading));

    final result = await _repo.search(query: query);

    result.when(
      (items) => emit(state.copyWith(
        listStatus: items.isEmpty ? BaseStatus.empty : BaseStatus.success,
        items: items,
      )),
      (failure) => emit(state.copyWith(
        listStatus: BaseStatus.error,
        errorMessage: failure.message,
      )),
    );
  }

  Future<void> create({required String name, required double price}) async {
    if (state.saveStatus.isLoading) return; // a second tap never sends twice
    emit(state.copyWith(saveStatus: BaseStatus.loading, errorMessage: null));

    final result = await _repo.create(name: name, price: price);

    result.when(
      (item) => emit(state.copyWith(
        saveStatus: BaseStatus.success,
        savedItem: item,
        items: [item, ...state.items],
        // The first item of an empty list must leave `empty`, or the screen keeps
        // drawing the empty state over a list that now has a row.
        listStatus: state.listStatus.isEmpty ? BaseStatus.success : null,
      )),
      (failure) => emit(state.copyWith(
        saveStatus: BaseStatus.error,
        errorMessage: failure.message,
      )),
    );
  }
}
```

Cubit rules:

1. **`result.when(onSuccess, onError)`** — no `if (result.isSuccess)`, no `try/catch`.
2. **Always emit `loading` first**, so the UI can never miss the transition.
3. **Empty is a status, not an inference** — `items.isEmpty ? empty : success`. The widget
   should not have to decide whether an empty list means "no data" or "not loaded yet".
4. **Override `emit` with an `isClosed` guard** on any cubit that survives an await while
   its screen can pop.
5. **The cubit holds no `BuildContext`**, no controllers, no timers that belong to a widget.
   Text controllers and debounce timers stay in the `State` — they're UI, not app state.
6. **Never `emit` from a getter.** A method mutates, a getter reads.
7. **A write refuses to start while its own status is `loading`** (first line of the
   method) — the button is locked too (§14.10), but the cubit is the last defence.
8. **Per-user data resets with the session** — an app-lifetime cubit's cache is cleared on
   logout, or the next user inherits it.

### 9.3 Which cubit goes where

| Lifetime | Registration | Example |
|---|---|---|
| Whole app | `registerLazySingleton` + `BlocProvider.value` at root | `UserCubit`, `AppSettingsCubit`, `CatalogCubit` |
| One flow, isolated per run | `registerFactory` | a draft/wizard cubit — a fresh one per session so nothing leaks between runs |
| One screen / sheet | `BlocProvider(create: …)` on the screen | `ItemCubit`, a picker cubit |

Screen-scoped cubits are created by the screen and disposed with it. Don't register a
cubit in GetIt just to avoid passing it down one widget.

---

## 10. Dependency injection

```dart
// core/di/service_locator.dart
final GetIt getIt = GetIt.instance;

/// Registers in dependency order: network → global cubits → feature cubits.
/// Repositories are lightweight and created on demand, so only the shared
/// network client and app-lifetime cubits live here.
void setUpServiceLocator() {
  _setUpNetwork();
  _setUpGlobalCubits();
  _setUpFeatureCubits();
}

void _setUpNetwork() {
  getIt.registerLazySingleton<NetworkService>(() => DioService());
}

void _setUpGlobalCubits() {
  getIt.registerLazySingleton<AppSettingsCubit>(() => AppSettingsCubit());
  getIt.registerLazySingleton<UserCubit>(() => UserCubit());
}

void _setUpFeatureCubits() {
  getIt.registerLazySingleton<CatalogCubit>(() => CatalogCubit());
  // Per-session state: a factory keeps each run isolated.
  getIt.registerFactory<DraftCubit>(() => DraftCubit());
}
```

Register against the **interface** (`registerLazySingleton<NetworkService>`), so a test can
`unregister` and swap in a mock with no production change.

Widgets read cubits through `context.read` / `context.watch`. `GetIt.I<X>()` is for
non-widget code — interceptors, other cubits, services.

---

## 11. App bootstrap

```dart
// main.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await CacheStorage.init();      // before anything reads settings
  await AppInfo.load();           // optional: never throws, version may stay unknown
  setUpServiceLocator();          // before the first widget builds

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      child: const App(),
    ),
  );
}
```

```dart
// src/app/app.dart
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<AppSettingsCubit>()),
        BlocProvider.value(value: getIt<UserCubit>()),
        BlocProvider.value(value: getIt<CatalogCubit>()),
      ],
      child: BlocBuilder<AppSettingsCubit, AppSettingsState>(
        builder: (context, settings) {
          return MaterialApp(
            title: ConstantManager.appName,
            debugShowCheckedModeBanner: false,
            navigatorKey: Go.key,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            localizationsDelegates: [
              ...context.localizationDelegates,
              ...GlobalMaterialLocalizations.delegates, // material_ui's (§1.4)
            ],
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            builder: (context, child) => MaterialUiCompatibilityBridge( // §1.4
              child: SkeletonizerConfig(                                // §14.2
                data: context.colors.isDark
                    ? const SkeletonizerConfigData.dark()
                    : const SkeletonizerConfigData.light(),
                child: MediaQuery.withClampedTextScaling(               // §20
                  maxScaleFactor: AppSize.maxTextScale,
                  child: child!,
                ),
              ),
            ),
            home: const AppGate(),
          );
        },
      ),
    );
  }
}
```

`BlocProvider.value` (not `create:`) for GetIt singletons — the locator owns them, the
provider only exposes them.

### The gate

One widget decides the top-level screen from bootstrap facts. No route strings, no
redirect guards scattered across screens.

```dart
// src/app/app_gate.dart
class AppGate extends StatefulWidget {
  const AppGate({super.key});
  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool _bootstrapped = false;

  /// Guarantees the splash plays through even when bootstrap resolves instantly.
  bool _minSplashElapsed = false;
  static const Duration _minSplash = Duration(milliseconds: 2000);

  /// A `Timer`, not `Future.delayed`: it is cancelled in `dispose`, so a widget test
  /// that mounts the gate doesn't fail with "a Timer is still pending".
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _bootstrap();
    _splashTimer = Timer(_minSplash, () {
      if (mounted) setState(() => _minSplashElapsed = true);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    // Capture cubits BEFORE any await — never use context across an async gap.
    final user = context.read<UserCubit>();
    await user.restoreSession();
    if (mounted) setState(() => _bootstrapped = true);
  }

  @override
  Widget build(BuildContext context) {
    final showSplash = !_bootstrapped || !_minSplashElapsed;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: showSplash ? const SplashScreen() : _buildFlow(),
    );
  }

  Widget _buildFlow() {
    return BlocBuilder<UserCubit, UserState>(
      builder: (_, state) =>
          state.status.isLoggedIn ? const HomeScreen() : const LoginScreen(),
    );
  }
}
```

---

## 12. Session cubit pattern (auth)

The shape to copy for any app with a login. It owns token persistence, restore-on-launch,
and the forced-logout path the interceptor triggers.

```dart
class UserCubit extends Cubit<UserState> {
  UserCubit({AuthRepository? repository})
      : _repo = repository ?? AuthRepository(),
        super(UserState.initial());

  final AuthRepository _repo;
  static UserCubit get instance => GetIt.I<UserCubit>();
  NetworkService get _network => GetIt.I<NetworkService>();

  @override
  void emit(UserState state) { if (!isClosed) super.emit(state); }

  bool get isLoggedIn => state.status == UserStatus.loggedIn;

  // ── Restore on launch ────────────────────────────────
  Future<bool> restoreSession() async {
    final token = await SecureStorage.read(ConstantManager.tokenKey);
    if (token == null || token.isEmpty) return false;

    _network.setToken(token);
    final result = await _repo.me();

    return result.when(
      (user) {
        emit(state.copyWith(user: user, status: UserStatus.loggedIn));
        return true;
      },
      (failure) {
        // Auth failures invalidate the token; a transient server error keeps it
        // and lets the user retry from home instead of forcing a re-login.
        if (failure is UnauthorizedFailure || failure is ForbiddenFailure) {
          return false;
        }
        emit(state.copyWith(status: UserStatus.loggedIn));
        return true;
      },
    );
  }

  // ── Login ────────────────────────────────────────────
  Future<void> login(String password) async {
    emit(state.copyWith(loginStatus: BaseStatus.loading, errorMessage: null));

    final result = await _repo.login(password);

    await result.when(
      (session) async {
        await SecureStorage.write(ConstantManager.tokenKey, session.token);
        _network.setToken(session.token);
        emit(state.copyWith(
          user: session.user,
          status: UserStatus.loggedIn,
          loginStatus: BaseStatus.success,
        ));
      },
      (failure) async => emit(state.copyWith(
        loginStatus: BaseStatus.error,
        errorMessage: failure.message,
      )),
    );
  }

  Future<void> logout() async {
    if (!isLoggedIn) return;
    await _repo.logout();   // tell the server first, while the token still works
    await _clearSession();
  }

  // ── Forced logout on 401 (called by the interceptor) ──
  bool _handlingUnauthorized = false;

  void handleUnauthorized() {
    // Re-entrancy guard: a burst of parallel 401s must produce ONE logout,
    // not one snackbar and one state reset per in-flight request.
    if (_handlingUnauthorized || !isLoggedIn) return;
    _handlingUnauthorized = true;

    MyLogger.warning('Session expired (401) — forcing logout.');
    MessageUtils.showSnackBar(LocaleKeys.sessionExpired.tr(),
        type: MessageType.warning);
    // Release the guard only once the session is gone. A microtask reset let a 401
    // landing while the token was still being deleted (isLoggedIn still true) run a
    // second logout and a second snackbar.
    _clearSession().whenComplete(() => _handlingUnauthorized = false);
  }

  Future<void> _clearSession() async {
    await SecureStorage.delete(ConstantManager.tokenKey);
    _network.removeToken();
    emit(UserState.initial());
  }
}
```

**With refresh tokens**, a 401 triggers **one** shared refresh (every request awaits the
same in-flight `Future`, then retries once — parallel refreshes of a single-use token end the
session); only a refused refresh calls `handleUnauthorized`, a timed-out one keeps the tokens.

---

## 13. Settings cubit (theme + locale)

Persisted, and built synchronously from cache so the first frame is already correct.

```dart
class AppSettingsCubit extends Cubit<AppSettingsState> {
  AppSettingsCubit() : super(AppSettingsState.fromCache());

  void setThemeMode(ThemeMode mode) {
    CacheStorage.write(ConstantManager.themeModeKey, mode.name);
    emit(state.copyWith(themeMode: mode));
  }

  void toggleTheme() => setThemeMode(
      state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);

  Future<void> setLocale(BuildContext context, Locale locale) async {
    await CacheStorage.write(ConstantManager.localeKey, locale.languageCode);
    if (context.mounted) await context.setLocale(locale);
    emit(state.copyWith(locale: locale));
  }
}

class AppSettingsState extends Equatable {
  final ThemeMode themeMode;
  final Locale locale;

  const AppSettingsState({required this.themeMode, required this.locale});

  factory AppSettingsState.fromCache() {
    final themeName = CacheStorage.read(ConstantManager.themeModeKey) as String?;
    final localeCode = CacheStorage.read(ConstantManager.localeKey) as String?;
    return AppSettingsState(
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == themeName,
        orElse: () => ThemeMode.system,
      ),
      locale: Locale(localeCode ?? 'en'),
    );
  }

  bool get isArabic => locale.languageCode == 'ar';

  AppSettingsState copyWith({ThemeMode? themeMode, Locale? locale}) =>
      AppSettingsState(
        themeMode: themeMode ?? this.themeMode,
        locale: locale ?? this.locale,
      );

  @override
  List<Object?> get props => [themeMode, locale];
}
```

---

## 14. UI conventions

### 14.1 Builder vs Consumer vs Listener

| Widget | Use for |
|---|---|
| `BlocBuilder` | pure rendering from state |
| `BlocListener` | one-shot side effects: snackbar, navigation, clearing a field |
| `BlocConsumer` | both at once — the common case for a form |
| `BlocSelector` | rebuilding on one field of a fat state |

Always narrow with `buildWhen` / `listenWhen` when the state has several statuses:

```dart
BlocConsumer<ItemCubit, ItemState>(
  listenWhen: (p, c) => p.saveStatus != c.saveStatus,
  listener: (context, state) {
    if (state.saveStatus.isSuccess) {
      Go.back(state.savedItem);
      MessageUtils.showSnackBar(LocaleKeys.saved.tr(), type: MessageType.success);
    }
    if (state.saveStatus.isError) {
      MessageUtils.showSnackBar(state.errorMessage ?? LocaleKeys.serverError,
          type: MessageType.error);
    }
  },
  buildWhen: (p, c) => p.listStatus != c.listStatus || p.items != c.items,
  builder: (context, state) => state.listStatus.when(
    initial: () => const SizedBox.shrink(),
    loading: () => const ItemListSkeleton(),
    success: () => _List(items: state.items),
    empty:   () => const EmptyView(),
    error:   () => ErrorView(
      message: state.errorMessage,
      onRetry: () => context.read<ItemCubit>().load(),
    ),
  ),
)
```

`BaseStatus.when` makes it structurally impossible to forget the empty or error branch.
`EmptyView` / `ErrorView` stand for the shared `EmptyState` / `LoadFailedState` (§14.8).
A failed **re**load over data already shown keeps the data, with a banner and *Retry*.

### 14.2 Loading: skeletons for content, spinner for buttons

Never a centred `CircularProgressIndicator` for a list. Each skeleton mirrors the real
widget it replaces — same card shape, same grid delegate, same row rhythm — so the swap to
real content is seamless.

```dart
class ItemListSkeleton extends StatelessWidget {
  const ItemListSkeleton({super.key, this.itemCount = 7});
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer.zone(
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSize.s12),
        itemCount: itemCount,
        itemBuilder: (_, _) => const _ItemCardBone(),
      ),
    );
  }
}

class _ItemCardBone extends StatelessWidget {
  const _ItemCardBone();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSize.s12),
      child: Padding(
        padding: const EdgeInsets.all(AppSize.s12),
        child: Row(
          children: const [
            Bone.square(size: 52, uniRadius: AppSize.radiusSmall),
            SizedBox(width: AppSize.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Bone.text(width: 130),
                  SizedBox(height: AppSize.s8),
                  Bone.text(width: 68, fontSize: 12),
                ],
              ),
            ),
            Bone.text(width: 44),
          ],
        ),
      ),
    );
  }
}
```

`Skeletonizer.zone` renders real chrome (Card, ListTile, Container) as-is and shimmers only
the `Bone`s. Provide the colours once, through `SkeletonizerConfig` in `MaterialApp.builder`
(§11), and every skeleton is light/dark aware with no per-call configuration. (Not as a
`ThemeData` extension: under `material_ui` the type no longer fits, and 3.x removed it.)

Buttons get the one standard spinner:

```dart
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key, this.size = 18, this.color, this.strokeWidth = 2})
      : _followLabel = false;

  /// Stands in for a button's label: drawn in the colour the label would have. A
  /// waiting button is a *disabled* one, and white on the disabled grey is invisible —
  /// the button just pressed looks blank, i.e. hung.
  const ButtonSpinner.onButton({super.key, this.size = 18, this.strokeWidth = 2})
      : color = null,
        _followLabel = true;

  final double size;
  final Color? color;      // null → theme primary (or the label colour for .onButton)
  final double strokeWidth;
  final bool _followLabel;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(
          strokeWidth: strokeWidth,
          color: color ??
              (_followLabel ? DefaultTextStyle.of(context).style.color : null),
        ),
      );
}

// usage
ElevatedButton(
  onPressed: loading ? null : _submit,
  child: loading
      ? const ButtonSpinner.onButton(size: 20)
      : Text(LocaleKeys.save.tr()),
)
```

### 14.3 Context-free snackbars

```dart
enum MessageType { info, success, error, warning }

class MessageUtils {
  MessageUtils._();

  /// A failure message is either a server sentence or a locale key (`checkInternet`).
  /// Keys never contain a space, so a sentence passes straight through instead of being
  /// looked up, missed and logged as a "missing key". Use it wherever a message is
  /// printed (`LoadFailedState`, dialogs) — never `failure.message.tr()`.
  static String resolve(String text) => text.contains(' ') ? text : text.tr();

  /// [text] may be a raw string or a locale key — keys resolve, others pass through.
  static void showSnackBar(String text, {MessageType type = MessageType.info}) {
    final ctx = Go.context;
    if (ctx == null) return;
    final messenger = ScaffoldMessenger.maybeOf(ctx);
    if (messenger == null) return;

    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(resolve(text), style: TextStyle(color: _onColor(ctx, type))),
        backgroundColor: _color(ctx, type),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ));
  }

  // Each fill has its own text colour, AA (4.5:1) in both themes. The old fills sat
  // under the default onInverseSurface text: green.shade600 3.3:1 and orange.shade700
  // 2.7:1 in light, and dark text on them in dark mode.
  static Color _color(BuildContext ctx, MessageType type) {
    final scheme = Theme.of(ctx).colorScheme;
    switch (type) {
      case MessageType.success: return Colors.green.shade800;       // 5.1:1 under white
      case MessageType.error:   return scheme.error;
      case MessageType.warning: return const Color(0xFFB45309);     // 5.0:1 under white
      case MessageType.info:    return scheme.inverseSurface;
    }
  }

  static Color _onColor(BuildContext ctx, MessageType type) {
    final scheme = Theme.of(ctx).colorScheme;
    switch (type) {
      case MessageType.success:
      case MessageType.warning: return Colors.white;
      case MessageType.error:   return scheme.onError;
      case MessageType.info:    return scheme.onInverseSurface;
    }
  }
}
```

- *Undo* / *Retry* is a `SnackBarAction` and stays ≥ 5 s; a long sentence gets ~1 s per extra
  60 characters (cap 8 s). **Say success after every write**, failures in the server's words.

### 14.4 Sizing scale — no magic numbers

```dart
class AppSize {
  AppSize._();

  // Spacing
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s48 = 48;

  // Radii
  static const double radiusSmall = 8;
  static const double radius = 14;      // chips, small elements
  static const double radius2xl = 16;   // cards, buttons, list items
  static const double radius3xl = 24;   // gate cards, bottom sheets
  static const double radiusFull = 999; // dots, avatars, pills

  // Fixed heights
  static const double buttonHeight = 56;
  static const double buttonHeightSecondary = 48;
  static const double chipHeight = 36;
  static const double topBarHeight = 56;

  // Accessibility (§20)
  static const double minTouchTarget = 44; // hit-box floor; a control may be *drawn* smaller
  static const double maxTextScale = 1.3;  // system font size followed up to here, then held
}
```

### 14.5 Theme

One `_build(Brightness)` producing both themes from a seeded `ColorScheme`, with every
component theme set once so screens never restyle a button:

```dart
class AppTheme {
  AppTheme._();
  static const String fontFamily = 'AppFont';

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark  => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final scheme = ColorScheme.fromSeed(
      seedColor: ColorManager.primary,
      brightness: brightness,
      primary: ColorManager.primary,
      error: ColorManager.danger,
      surface: isDark ? ColorManager.darkSurface : ColorManager.lightSurface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor:
          isDark ? ColorManager.darkBackground : ColorManager.lightBackground,
      appBarTheme: AppBarTheme(/* … */),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSize.radius2xl),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSize.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSize.radius2xl),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(/* … */),
      // Android pushes take the app's transition; iOS keeps Cupertino for edge-swipe back.
      // A custom slide must flip under RTL (§15.1).
      pageTransitionsTheme: const PageTransitionsTheme(/* … */),
      extensions: [isDark ? AppColors.dark : AppColors.light], // §14.6
    );
  }
}
```

Widgets read `Theme.of(context).colorScheme.*` and `textTheme.*`. `ColorManager` constants
are for the theme file and for brand-fixed surfaces (splash gradient, logo) only.

- **Theme every button family once** (`ElevatedButton` page-level, `FilledButton` inline
  primary, `OutlinedButton`, `TextButton`) — unthemed, two primaries come out two shapes.
- **`styleFrom(textStyle:)` replaces the theme's text style and drops `fontFamily`** — an
  Arabic label falls back to a font that may lack the glyphs. Style the `Text` instead.
- No `textColor` in `ListTileTheme` (it overrides the muted subtitle too); money and times
  in a column use `FontFeature.tabularFigures()`.

### 14.6 Colours — the `AppColors` theme extension

`ColorManager` holds raw tokens; `AppColors` holds the **per-mode decisions** and is
registered on both `ThemeData`s. Widgets read `colorScheme` first and `context.colors` for
what Material has no name for. Never `brightness == Brightness.dark ? a : b` at a call
site — screens written that way end up light-only, because they never asked.

```dart
// config/theme/app_colors.dart
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({required this.isDark, required this.page, required this.surface,
      required this.surfaceRaised, required this.heading, required this.muted,
      required this.brand, required this.success, required this.warning,
      required this.danger});

  final bool isDark;
  final Color page, surface, surfaceRaised; // three steps, in dark too
  final Color heading, muted;               // heading: off-white in dark, never #FFFFFF
  final Color brand;                        // brand as a FOREGROUND (text, icons, outlines)
  final Color success, warning, danger;     // lifted variants in dark

  /// The only way to tint a badge background: dark needs ~2× the alpha of light.
  Color tint(Color c) => c.withValues(alpha: isDark ? 0.22 : 0.12);

  static const light = AppColors(/* ColorManager light tokens */);
  static const dark = AppColors(/* ColorManager dark tokens */);

  @override
  AppColors copyWith() => this;
  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
```

- **Three dark surfaces** (page → surface → raised): with one, cards lose their edges.
- **Write-brand ≠ fill-brand:** a saturated blue is ~3.6:1 as text on a dark page (fails AA);
  `colors.brand` is the light foreground, `colorScheme.primary` the fill under white labels.
- **Semantic colours are lifted for dark** — store a tone (`StatusTone.success`), never a hex.
- **Dark text is off-white (≈ #E7EBF3)**, never #FFFFFF — pure white blooms on near-black;
  off-white still clears 13:1. Opacity is not hierarchy (white at 72% fell to 3.4:1).
- **A gradient never fades to `Colors.transparent`** (transparent *black* — the midpoint
  goes grey); fade to the same colour at alpha 0. A test holds text ≥ 4.5:1 (§20).

### 14.7 Motion — one vocabulary

`core/widgets/motion.dart` is the only place a duration or curve is chosen:

```dart
class AppMotion {
  AppMotion._();
  static const micro = Duration(milliseconds: 120);      // press, chip fill
  static const quick = Duration(milliseconds: 200);      // one widget changes state
  static const standard = Duration(milliseconds: 300);   // section, route
  static const deliberate = Duration(milliseconds: 420); // the eye must follow it
  static const leaving = Duration(milliseconds: 180);    // leaving is faster than arriving
  static const Curve enter = Cubic(0.05, 0.7, 0.1, 1.0); // M3 emphasized decelerate

  static bool reduced(BuildContext c) => MediaQuery.maybeDisableAnimationsOf(c) ?? false;
  static Duration of(BuildContext c, Duration d) => reduced(c) ? Duration.zero : d;

  /// Stops growing after [cap] items, so row 200 arrives with row 1.
  static Duration stagger(int i, {int cap = 8}) => Duration(milliseconds: 40 * i.clamp(0, cap));
}
```

- **Nothing invents a duration** (six timings feel assembled); past `deliberate` is lag.
- **Only transform and opacity** — no `BackdropFilter`, animated blur or `BoxShadow`: they
  re-rasterise every frame and drop frames on mid-range Android.
- **Never animate what the user is aiming at** — a sliding keypad makes taps miss.
- **No `Future.delayed` delays** — uncancellable, and `testWidgets` fails on pending timers.
  Use dead time at the head of an `Interval` on the widget's own controller.
- **No loop on a screen nobody waits on** — it keeps the raster thread awake and
  `pumpAndSettle` hangs. A deliberate exception: one shared ticker, transform only, whole
  turns per cycle (no seam). **Reduced motion renders the end state.**

### 14.8 Empty and failed states — two opposite facts

- **`EmptyState`** is the only empty view — a mark, the fact, the reason, the way out:
  icon medallion, `title` and/or `message`, an `action` ≤ 240 dp wide, `compact` inside
  cards and sheets, muted tone. One-shot entrance that settles.
- **`LoadFailedState(message:, onRetry:, retrying:)`** — `EmptyState` in the danger tone,
  `MessageUtils.resolve(message)`, a *Retry* that waits while `retrying`. **A failed load is
  never drawn as empty**: "nothing here" over a failed fetch is a false statement.
- A filter matching nothing says so with *Clear filters*. A search still running is not
  empty; its skeleton mirrors the head matter too, or the screen jumps when data lands.

### 14.9 Sheets and confirmations

- **Every bottom sheet is a `SheetScaffold`:** handle, title, close, scrolling body,
  **pinned footer**, lifted by `MediaQuery.viewInsetsOf(context).bottom`, ≤ 92 % tall, shown
  with `isScrollControlled`, `useSafeArea` and `maxWidth: Breakpoints.columnWide`. Typed
  input or a money write opens it non-dismissible (a drag doesn't ask); `busy` holds it open.
- **Every confirm is `confirmAction(context, title:, message:, confirmLabel:,
  destructive:) → Future<bool>`:** a title always, the consequence in the message, confirm
  as a `FilledButton` in `colorScheme.error` when it deletes, closes, cancels or moves money
  — one look for every confirm teaches people to tap through. Background news is a snackbar,
  never a dialog over a form in progress.

### 14.10 Locking an action while its request runs

- **Every action that starts a request locks until it returns:** the pressed button on
  `ButtonSpinner.onButton()`, the others disabled, back held (`PopScope`) through a loop of
  requests, and the cubit refusing a second start (§9.2 rule 7).
- **A timeout on a write is "outcome unknown", not "failed":** a connection error never
  arrived; a send/receive timeout may have landed. Map them apart and never blindly re-`POST`
  a create — keep the returned id as a checkpoint, look the record up, or send an
  idempotency key. A code meaning "already done" (`ALREADY_PAID`) is success.
- **A slow reply to an older query is dropped:** number each search and ignore any answer
  that isn't the latest, or "ab" can paint the results for "a".

### 14.11 Forms and amount input

```dart
// core/helpers/amount_input.dart
/// Western digits and one `.` for whatever was typed: ٠-٩ and ۰-۹, `٫` or `,` as the point.
String normaliseDigits(String raw) => String.fromCharCodes(raw.trim().runes.map((r) =>
    r >= 0x0660 && r <= 0x0669 ? r - 0x0660 + 0x30
    : r >= 0x06F0 && r <= 0x06F9 ? r - 0x06F0 + 0x30
    : r == 0x066B || r == 0x002C ? 0x2E : r));

/// 0 for anything unusable — it runs on every keystroke, empty field included.
double parseAmount(String raw) {
  final v = double.tryParse(normaliseDigits(raw)) ?? 0;
  return v.isFinite && v > 0 ? v : 0;
}

/// Digits from either keyboard and ONE separator (refuses `1.2.3`).
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter();
  static final _ok = RegExp(r'^[0-9٠-٩۰-۹]*([.,٫][0-9٠-٩۰-۹]*)?$');
  static const List<TextInputFormatter> list = [AmountInputFormatter()];

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      _ok.hasMatch(newValue.text) ? newValue : oldValue;
}
```

- **Every amount field** uses `AmountInputFormatter.list` + `parseAmount` — an Arabic
  keyboard types `٣٫٥`, which `[0-9.]` blocks and `double.parse` refuses.
- **Blank sends `null`, never `""`** (`copyWith` then needs a `clearX` flag). **Commit on
  every keystroke** — a button tap doesn't unfocus, so a blur-committed value goes out empty.
- **A number is never ellipsised** (`33.6…` is another number) — `FittedBox(fit: BoxFit.scaleDown)`.

### 14.12 Responsive layout

`core/widgets/responsive.dart`: `Breakpoints.tablet = 600`, `wide = 900` (two panes),
`column = 560` (widest a column of text and controls gets), `columnWide = 640` (lists,
details, sheets); `context.isTablet` / `isWideScreen` read `MediaQuery.sizeOf`.

- **`MediaQuery.sizeOf(context)`, never `MediaQuery.of(context).size`** — `.of` rebuilds on
  every inset, keyboard and text-scale change. Use `sizeOf`, `viewInsetsOf`, `paddingOf`.
- **Phones and tablets, both orientations:** one capped, centred column by default; a second
  pane only where landscape would waste half the width. Phone landscape is ~360–390 dp tall.
- Centre content by widening a scroll view's **own padding**; components measure
  **themselves** (`LayoutBuilder`). A `Wrap` of chips packs one end of a row; a `Flexible`
  beside a `Spacer` splits width evenly (make the label `Expanded`). No `IntrinsicHeight` in
  list rows; decode images at `cacheWidth`.

---

## 15. Localization

```bash
flutter pub add easy_localization
mkdir -p assets/translations   # en.json, ar.json
```

Regenerate keys after every edit to the JSON:

```bash
dart run easy_localization:generate -S assets/translations -O lib/src/config/language -o locale_keys.g.dart -f keys
dart run easy_localization:generate -S assets/translations -O lib/src/config/language -o codegen_loader.g.dart
```

Usage: `LocaleKeys.save.tr()`. Never a bare string in the UI. `LocaleKeys` constants are
also what the network layer throws as fallback messages, so an error surfaces already
translated.

RTL comes free from `MaterialApp.locale`; check padding with `EdgeInsetsDirectional` and
icons that imply direction.

English is `fallbackLocale` and `startLocale`; Arabic is the second locale, and every key
exists in both files from the first commit.

### 15.1 RTL rules

- **Directional everything:** `EdgeInsetsDirectional`, `AlignmentDirectional`,
  `PositionedDirectional`, `BorderRadiusDirectional`, `TextAlign.start` — never `left`/`right`;
  custom pointing icons get `matchTextDirection: true`.
- **Keypads stay left-to-right** — a mirrored PIN pad puts `3` where `1` was and muscle
  memory types the wrong code. Wrap keypads, phone numbers and codes in
  `Directionality(textDirection: TextDirection.ltr)`.
- **Route transitions flip:** forward is leftward in Arabic; a custom slide reads
  `Directionality.of(context)`, or it looks like going back.
- **Signed amounts carry a left-to-right mark** (`'\u200E$amount'`), or the minus of `-4.90`
  lands on the far side (`4.90-`).
- **Arabic needs vertical room:** no fixed text heights; check Arabic at 1.3× in the gallery.

### 15.2 Keys, numbers and dates

```dart
// tool/l10n_check.dart — key parity is a build failure, not a review comment.
import 'dart:convert';
import 'dart:io';

Iterable<String> keys(Map m, [String p = '']) => m.entries.expand((e) =>
    e.value is Map ? keys(e.value as Map, '$p${e.key}.') : ['$p${e.key}']);

void main() {
  Set<String> read(String l) => keys(jsonDecode(
      File('assets/translations/$l.json').readAsStringSync()) as Map).toSet();
  final en = read('en'), ar = read('ar');
  final bad = {...en.difference(ar), ...ar.difference(en)};
  if (bad.isEmpty) return;
  stderr.writeln('Keys in only one language:\n${bad.join('\n')}');
  exit(1);
}
```

- **A sentence is one key with placeholders** (`'Order #{}'` / `'طلب رقم {}'`), never two
  keys joined — word order differs per language.
- **Digits are decided once per app:** `NumberFormat`/`DateFormat` under `ar` print `٢٠٢٦`;
  values matching another system (server dates, ids) use `'en'`. An explicit-locale
  `DateFormat` throws unless `initializeDateFormatting()` ran. Input accepts both (§14.11).
- **Timestamps are instants, business dates are not:** a zoned stamp (`…Z`) is shown via
  `.toLocal()`; a calendar date (even `…T00:00:00Z`) never is — it would move a day west.
- **Bilingual server data** (`name` / `name_ar`): the app's language, then the other, never
  blank — read through `Json.text`, which trims (`??` skips only a *missing* key).

---

## 16. Testing

Structure mirrors `lib/`. Three kinds of test, in value order:

**1. Pure logic** (`domain/`, models, mappers) — no Flutter, no mocks, fastest and highest value:

```dart
test('failure mapping covers every exception', () {
  expect(mapExceptionToFailure(const UnauthorizedException('x')),
      isA<UnauthorizedFailure>());
  expect(mapExceptionToFailure(const NoInternetConnectionException('x')),
      isA<NoInternetFailure>());
});

test('price parses from a quoted decimal under an alternate key', () {
  final item = ItemModel.fromJson({'id': 1, 'unit_price': '7.50'});
  expect(item.price, 7.5);
});
```

**2. Cubits** with `bloc_test` + `mocktail` on the repository:

```dart
class _MockItemRepo extends Mock implements ItemRepository {}

void main() {
  late _MockItemRepo repo;
  setUp(() => repo = _MockItemRepo());

  blocTest<ItemCubit, ItemState>(
    'load success → loading then success with items',
    build: () {
      when(() => repo.search(query: any(named: 'query')))
          .thenAnswer((_) async => Success([const ItemModel(
              id: 1, name: 'A', price: 5, isActive: true)]));
      return ItemCubit(repository: repo);
    },
    act: (c) => c.load(),
    expect: () => [
      predicate<ItemState>((s) => s.listStatus.isLoading),
      predicate<ItemState>((s) => s.listStatus.isSuccess && s.items.length == 1),
    ],
  );

  blocTest<ItemCubit, ItemState>(
    'empty result → empty status, not success',
    build: () {
      when(() => repo.search(query: any(named: 'query')))
          .thenAnswer((_) async => const Success<List<ItemModel>, Failure>([]));
      return ItemCubit(repository: repo);
    },
    act: (c) => c.load(),
    expect: () => [
      predicate<ItemState>((s) => s.listStatus.isLoading),
      predicate<ItemState>((s) => s.listStatus.isEmpty),
    ],
  );
}
```

**3. Cubits that touch GetIt or plugins** — swap the singleton and mock the channels:

```dart
setUpAll(() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (_) async => null);
  SharedPreferences.setMockInitialValues({});
  await CacheStorage.init();
});

setUp(() {
  network = _MockNetwork();
  if (GetIt.I.isRegistered<NetworkService>()) {
    GetIt.I.unregister<NetworkService>();
  }
  GetIt.I.registerSingleton<NetworkService>(network);
  when(() => network.setToken(any())).thenReturn(null);
  when(() => network.removeToken()).thenReturn(null);
});
```

Registering against the interface is what makes this a two-line swap. Assert with
`predicate<State>((s) => …)` rather than full state equality — a new state field then
doesn't break twenty unrelated tests.

**4. Widgets and journeys** — the shipping repositories, models and cubits with only the
transport faked: a `FakeNetworkService` registered as `NetworkService` that routes on the
path, records every call (assert the **payload**) and answers with the backend's own JSON
(quoted decimals, `1`/`0`, envelopes) — proving the screen *shows* 7.00, not just that the
model parses `"7.00"`. Every widget test mounts through one `pumpApp`:

```dart
// test/support/app_harness.dart
Future<void> pumpApp(WidgetTester tester, Widget child, {
  List<BlocProvider> providers = const [],
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.light,
  Size surfaceSize = const Size(420, 900),
}) async {
  // View AND surface must agree: the canvas is the surface, MediaQuery is the view.
  // Left alone, the test paints 420×900 while MediaQuery.sizeOf says 800×600.
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = surfaceSize;
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() {
    tester.view.reset();
    return tester.binding.setSurfaceSize(null);
  });

  final app = Builder(builder: (context) => MaterialApp(
        navigatorKey: Go.key, // context-free snackbars land
        theme: AppTheme.light, darkTheme: AppTheme.dark, themeMode: themeMode,
        localizationsDelegates: [
          ...context.localizationDelegates, ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppSize.maxTextScale, child: child!), // the app's cap
        home: child,
      ));

  await tester.pumpWidget(EasyLocalization(
    supportedLocales: const [Locale('en'), Locale('ar')],
    path: 'assets/translations',
    assetLoader: const CodegenLoader(), // real strings: a raw-key assertion passes even
    fallbackLocale: const Locale('en'), // when the key is missing
    startLocale: locale,
    saveLocale: false,
    // Providers ABOVE MaterialApp, as in the app, so modal routes see them.
    child: providers.isEmpty ? app : MultiBlocProvider(providers: providers, child: app),
  ));
  await tester.pump(); // EasyLocalization resolves its loader on a future
  await tester.pump();
}
```

`setUpAll`: `SharedPreferences.setMockInitialValues({})`, `await CacheStorage.init()`,
`await EasyLocalization.ensureInitialized()`. Other sizes go through `surfaceSize` only.

**5. The UI gallery** — `test/tool/ui_gallery_test.dart` is a camera, not an assertion: it
renders the main screens to PNG (`UI_GALLERY_OUT=build/gallery fvm flutter test
test/tool/ui_gallery_test.dart`, skipped without the variable) at phone 390×844 light /
dark / **Arabic**, 360×640, phone landscape 844×390, tablet 1180×820 and 820×1180, and
**1.3× text** (`tester.platformDispatcher.textScaleFactorTestValue`). Per shot: load the
bundled fonts with `FontLoader` inside `tester.runAsync` (or every glyph is a box),
`pumpApp`, then capture inside `runAsync` (protected member — `// ignore:` it):
`(tester.binding.renderViews.first.debugLayer! as OffsetLayer).toImage(…)` →
`toByteData(format: ui.ImageByteFormat.png)` → file. A layout is looked at, not reasoned about.

Harness rules, each learned the hard way:

- **Fakes answer on a microtask, never a timer** (the test clock moves only on `pump`; a
  delayed fake deadlocks the first frame). Hold a fake on a `Completer` to see an in-flight frame.
- **No `pumpAndSettle` near a repeating animation** — use `pumpFrames`. **No real `dart:io`
  in `testWidgets`** (fake-async never completes it) — use an in-memory store; a `Future`
  made in `setUp` and awaited in the test hangs the same way.
- **Reset prefs through the live instance** (`setMockInitialValues` after `init` is ignored).
- **`find.byType` matches the exact `runtimeType`** — `OutlinedButton.icon` is a private
  subclass; use `find.byWidgetPredicate((w) => w is OutlinedButton)` or a key.
- **Arabic shaping and overflow are real only on a rasteriser** with the bundled fonts —
  the gallery, or `integration_test/` on a device.

---

## 17. Adding a feature — the checklist

1. `mkdir -p lib/src/features/<f>/{data/models,data/repositories,cubit,presentation}`
2. Add endpoints to `ApiConstants` (constants for static, functions for parameterised).
3. Model: `Equatable` + `fromJson` through `Json` + `props` + `copyWith` if it's mutated.
4. Repository: `extends BaseRepository`, one method per endpoint, each a single `guard(...)`.
5. State: `part of` the cubit, `BaseStatus` per async operation, `copyWith` with
   `errorMessage: errorMessage` (no `??`).
6. Cubit: injectable repository default, emit `loading` → `result.when(...)`, `isClosed`
   guard on `emit`.
7. Register it — GetIt only if app-lifetime; otherwise `BlocProvider(create:)` on the screen.
8. Screen: `BlocConsumer`, `status.when(...)`, a skeleton for content, `ButtonSpinner` in
   buttons, `MessageUtils` for feedback.
   - `EmptyState` for empty, `LoadFailedState` for a failed load (§14.8).
   - Every write locks its button with `ButtonSpinner.onButton()` (§14.10).
   - Sheets are `SheetScaffold`, confirms are `confirmAction` (§14.9).
   - Colours from `colorScheme` / `context.colors`, motion from `AppMotion`, layout with
     `MediaQuery.sizeOf` and `…Directional` widgets, 44 dp hit boxes.
9. Strings into **both** `assets/translations/en.json` and `ar.json`, regenerate `LocaleKeys`.
10. Tests: model parsing + cubit success/empty/error; a widget test through `pumpApp` for
    anything with money or a form.
11. Look at it: the UI gallery for the new screens — light, dark, Arabic, landscape, 1.3×.
12. `tool/check.sh` (format, l10n parity, analyze, test) is green.

---

## 18. Commands

```bash
flutter pub get
flutter analyze              # must be clean before every commit
flutter test
flutter build apk --debug
flutter build apk --release
flutter build appbundle --release
flutter build ipa --release

# Localization keys
dart run easy_localization:generate -S assets/translations -O lib/src/config/language -o locale_keys.g.dart -f keys

# Launcher icons (config lives in pubspec.yaml)
dart run flutter_launcher_icons
```

`analysis_options.yaml` starts from `package:flutter_lints/flutter.yaml`. Suppress per-line
with `// ignore:` rather than switching a rule off project-wide.

In practice every command is prefixed with `fvm` (§1.1), runs and builds pass
`--dart-define-from-file=env/<env>.json` (§1.2), release builds add `--obfuscate
--split-debug-info` (§22), and `tool/check.sh` (§1.3) is the pre-commit gate.

---

## 19. Anti-patterns — the failures this structure exists to prevent

| Anti-pattern | What goes wrong |
|---|---|
| `try/catch` in a cubit or widget | error handling drifts per screen; a stack trace reaches the user |
| `bool isLoading` + `String? error` | states like loading-with-a-stale-error become representable |
| `errorMessage ?? this.errorMessage` in `copyWith` | last failure's message reappears under the next success |
| `json['price'] as num` | a quoted decimal throws mid-`map` and drops the whole list |
| Token in SharedPreferences | readable on a rooted device |
| Centred spinner for a list | screen jumps on load; no sense of the incoming layout |
| Importing `dio` in a feature | the client can no longer be swapped or mocked |
| Registering every cubit as a singleton | a wizard's state leaks into the next run |
| `context` after an `await` | "used across async gaps" — capture cubits before the await |
| `emit` after the screen popped | `emit was called after close` — override `emit` with the `isClosed` guard |
| Hard-coded user strings | no translation, and the same wording drifts across screens |
| URL built at the call site | endpoint changes turn into a grep-and-pray |
| Upgrading the machine's global Flutter | every other project on the machine breaks at once |
| `MediaQuery.of(context).size` in a build | the widget rebuilds on every keyboard, inset and text-scale change |
| A failed load drawn as an empty list | people act on "there is nothing" when the truth is "we couldn't look" |
| A button left live while its request runs | a double tap sends twice — two orders, two payments |
| `Future.delayed` for a UI delay | can't be cancelled; widget tests fail with "pending timers" |
| `[0-9.]` filter or `double.parse` on an amount | an Arabic keyboard types nothing, or `٣٫٥` reads as missing |
| `left:`/`right:` padding, a mirrored keypad | Arabic layout breaks; a PIN typed from muscle memory comes out wrong |
| A version constant in Dart | every build ever shipped reports the same version |
| Secrets in the repo or in `--dart-define` | anyone with the source or the binary has them |

---

## 20. Accessibility

- **Text scale** is followed up to `AppSize.maxTextScale` (1.3) and held
  (`MediaQuery.withClampedTextScaling` in §11 and `pumpApp`) — unbounded, fixed-height
  controls clip; ignored, people who need it can't read the app.
- **Touch targets:** hit boxes ≥ `AppSize.minTouchTarget` (44 dp); a control may be *drawn*
  smaller inside one.
- **Semantics:** icon-only buttons carry `tooltip:`; custom tappables get
  `Semantics(button: true, label: …)`; decorative images `excludeFromSemantics: true`; a row
  read as one fact is `MergeSemantics`. Colour is never the only signal.
- **Contrast** ≥ 4.5:1 for text on every surface, both themes, held by a unit test over
  `AppColors` — contrast is `(max(La, Lb) + 0.05) / (min(La, Lb) + 0.05)` with
  `L = color.computeLuminance()`. Per screen: `tester.ensureSemantics()`, then
  `meetsGuideline(iOSTapTargetGuideline)` (44 dp), `labeledTapTargetGuideline`,
  `textContrastGuideline`.

---

## 21. Security

- **No secrets in the repo:** `env/*.json`, `key.properties`, `*.jks`, `*.keystore`, `*.p8`,
  `*.p12`, `.env` are git-ignored from the first commit. A real secret (payment, admin,
  third-party server keys) never ships in the app, not even as a define — it lives on the
  server; the app holds only the user's own token.
- **Tokens only in `SecureStorage`** (§7.3) — never in prefs, logs (`MyLogger.redact`),
  URLs, analytics or crash reports.
- **An uninstall leaves no session:** iOS keeps the Keychain after deletion and Android
  restores app data onto other phones. Exclude secure storage from Android backup
  (`dataExtractionRules`), and from the first release (added later, it signs everyone out
  once) wipe it on a fresh install — in `main()` after `CacheStorage.init()`:
  `if (!CacheStorage.contains(installMarkerKey)) { await SecureStorage.deleteAll();
  await CacheStorage.write(installMarkerKey, true); }`.
- **HTTPS in release;** cleartext only for a LAN/dev host, scoped to it (Android
  `network_security_config.xml`, iOS ATS exception) — never app-wide.

---

## 22. Release hardening

```bash
# same flags for ipa, macos and windows
fvm flutter build appbundle --release --obfuscate \
  --split-debug-info=build/symbols/1.2.0+17 --dart-define-from-file=env/prod.json
```

- **Keep each build's symbols** (outside git, backed up) — an obfuscated trace is unreadable
  without them (`fvm flutter symbolize`). Never branch on `runtimeType.toString()`; persist
  enums by `.name`. One version source; the build number rises on **every** upload.
- **Signing:** Android upload keystore + `key.properties` outside git, Play App Signing; iOS
  automatic signing. Never a debug-signed release.
- **iOS UIScene life cycle:** iOS 27 traps on launch without a scene manifest. `Info.plist`
  names `FlutterSceneDelegate` **and** `UISceneStoryboardFile = Main` (else a black screen),
  plugins register in `didInitializeImplicitFlutterEngine`; launch anything changed under
  `ios/Runner/` on a simulator before it ships.
- **Icons:** no alpha on iOS (`remove_alpha_ios: true`); the Android adaptive background
  fills the 108 dp tile, foreground inset ~16 %.
- **Run the release build on a device before upload.** Free test channels: Firebase App
  Distribution, TestFlight, a GitHub release APK.

---

## 23. Desktop targets — macOS and Windows

- `fvm flutter create --platforms=macos,windows .`; macOS builds on a Mac (Xcode), Windows on
  Windows (Visual Studio 2022 Community, free). Requests send `X-Client: desktop`.
- **Window size** needs no package — a first-launch size and the layout's minimum. macOS:
  in `MainFlutterWindow.awakeFromNib()` after `setFrame`,
  `self.setContentSize(NSSize(width: 1280, height: 800))` and
  `self.contentMinSize = NSSize(width: 960, height: 640)`. Windows: the first size is
  `Win32Window::Size size(1280, 800)` in `main.cpp`; the minimum goes in the switch of
  `FlutterWindow::MessageHandler` (`flutter_window.cpp`), in physical pixels:

```cpp
case WM_GETMINMAXINFO: {
  const double s = FlutterDesktopGetDpiForHWND(hwnd) / 96.0;
  reinterpret_cast<MINMAXINFO*>(lparam)->ptMinTrackSize = {LONG(960 * s), LONG(640 * s)};
  return 0;
}
```

  `window_manager` (free) only when Dart must drive the window; pin it (0.7.x needs Flutter
  3.50 and was rebuilt on `nativeapi` in 0.6).
- **Desktop = wide layout + mouse and keyboard:** hover states, `SelectionArea` for copyable
  text, `CallbackShortcuts` (Ctrl/Cmd+S, Esc closes a sheet), Tab order, visible scrollbars,
  a refresh button (`RefreshIndicator` ignores a mouse).
- **Platform channels:** a free plugin first; otherwise one Dart class per channel in
  `core/platform/` behind an interface (mocked in tests), named `app_name/<feature>`, with
  `FlutterMethodChannel` in `MainFlutterWindow.swift` and
  `flutter::MethodChannel<flutter::EncodableValue>` in `flutter_window.cpp`. A
  `MissingPluginException` is a typed failure, never a crash; many methods → Pigeon.
- **macOS sandbox:** HTTP needs `com.apple.security.network.client` in **both**
  `DebugProfile.entitlements` and `Release.entitlements` (else it fails in release only);
  `flutter_secure_storage` needs Keychain Sharing.
- **Signing:** macOS outside the App Store needs Developer ID + notarization (paid) — free
  route: unsigned builds for internal machines. Windows certificates cost money — free route:
  an MSIX (`msix` package) with a self-signed certificate trusted internally, or a zip.

---

## Changelog

**2.0 — 2026-11-30**

- **Added:** version header and the bilingual / free-only constants; Version check; §1.1–§1.4
  (FVM, environments, lints + `tool/check.sh`, `material_ui`); §5.7; §7.6; cubit rules 7–8;
  refresh-token note (§12); §14.6–§14.12; §15.1–§15.2; §16 parts 4–5 and harness rules;
  §20–§23; new rows in §0, §17 and §19.
- **Changed:** pubspec bumped within majors (Version check); `material_ui` and
  `package_info_plus` added; floor Dart 3.13 / Flutter 3.47; `App` gets `material_ui`
  localizations and a `builder` (bridge, `SkeletonizerConfig`, text-scale cap); skeleton
  colours leave `ThemeData.extensions`; `AppColors` in `AppTheme`; `MessageUtils.resolve`;
  `AppSize.minTouchTarget` / `maxTextScale`; `AppInfo.load()` in `main`.
- **Fixed:** unencoded `q` in `ApiConstants.search`; `ItemCubit.create` left `listStatus` at
  `empty`; `handleUnauthorized` released its guard before the session cleared (double
  logout); `ButtonSpinner` white on a disabled button; snackbar fills below AA;
  `AppGate`'s uncancellable `Future.delayed`.

**1.0** — the original technique.
