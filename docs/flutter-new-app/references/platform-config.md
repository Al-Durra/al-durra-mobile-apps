# Platform configuration: Android and iOS

Set these once at project creation. Re-check them before every store upload.

## 0. Create

```bash
fvm use <stable> --force                      # writes .fvmrc (technique §1.1)
fvm flutter create --org com.<company> --project-name <snake_name> --platforms=android,ios .
```

Then set the final IDs. They can't change after the first upload:

- **Android:** `android/app/build.gradle.kts` → `namespace` and `applicationId`. Move `MainActivity.kt` to the matching package folder.
- **iOS:** Xcode → Runner → Signing & Capabilities → Bundle Identifier. Do it for **Debug, Release and Profile**, plus `RunnerTests` (`<id>.RunnerTests`).
- **Flavors** (when asked): `productFlavors { dev { applicationIdSuffix ".dev" } prod {} }` plus iOS schemes and xcconfigs per flavor. Display names get a `DEV` suffix so testers can tell the builds apart.

---

## 1. Android

### `android/app/build.gradle.kts`

```kotlin
import java.util.Properties

val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")            // git-ignored
    if (f.exists()) f.inputStream().use { load(it) }
}
val localProperties = Properties().apply {
    val f = rootProject.file("local.properties")          // git-ignored by Flutter
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "com.company.app"
    compileSdk = 37                       // latest stable SDK (2026-12); plugins like notifications 23 need it
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true   // only if a plugin needs java.time on old APIs (e.g. local notifications)
    }

    defaultConfig {
        applicationId = "com.company.app"
        minSdk = 24                       // Firebase / secure storage baseline
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Maps key from local.properties or CI env, never committed
        manifestPlaceholders["mapsApiKey"] =
            localProperties.getProperty("MAPS_API_KEY") ?: System.getenv("MAPS_API_KEY") ?: ""
    }

    signingConfigs {
        if (keystoreProperties.isNotEmpty()) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // No key.properties → unsigned release: it can't be uploaded by mistake. Never debug-signed.
            signingConfig = signingConfigs.findByName("release")
            // R8 shrink/obfuscate is on by default for Flutter release builds
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5") // with the flag above
}
```

If AGP's `lintVital` crashes on CI (a bug in lint itself), set `lint { checkReleaseBuilds = false }` and run `./gradlew lint` by hand.

### `AndroidManifest.xml` (main)

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <!-- Only what features use; each with a reason in the brief. Examples: -->
    <!-- <uses-permission android:name="android.permission.CAMERA"/> -->
    <!-- <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/> -->
    <!-- <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/> -->
    <!-- Photos: use the system Photo Picker (image_picker) → no READ_MEDIA_* permission needed -->

    <application
        android:label="@string/app_name"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:allowBackup="false"
        android:fullBackupContent="false"
        android:dataExtractionRules="@xml/data_extraction_rules"
        android:localeConfig="@xml/locales_config"
        android:enableOnBackInvokedCallback="true">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:taskAffinity=""
            android:theme="@style/LaunchTheme"
            android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
            android:hardwareAccelerated="true"
            android:windowSoftInputMode="adjustResize">
            <meta-data android:name="io.flutter.embedding.android.NormalTheme" android:resource="@style/NormalTheme"/>
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
            <!-- App Links (when a domain is given): autoVerify + assetlinks.json on the domain -->
        </activity>
        <!-- Google Maps (only when used) -->
        <meta-data android:name="com.google.android.geo.API_KEY" android:value="${mapsApiKey}"/>
        <meta-data android:name="flutterEmbedding" android:value="2"/>
    </application>
    <queries>
        <intent><action android:name="android.intent.action.PROCESS_TEXT"/><data android:mimeType="text/plain"/></intent>
        <!-- url_launcher targets the app opens -->
        <intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent>
        <intent><action android:name="android.intent.action.SENDTO"/><data android:scheme="mailto"/></intent>
        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
    </queries>
</manifest>
```

### Supporting files

- `res/xml/data_extraction_rules.xml`. On Android 12+, `allowBackup=false` does **not** stop device-to-device transfer, so exclude everything:

```xml
<data-extraction-rules>
  <cloud-backup>
    <exclude domain="root"/><exclude domain="file"/><exclude domain="database"/>
    <exclude domain="sharedpref"/><exclude domain="external"/>
  </cloud-backup>
  <device-transfer>
    <exclude domain="root"/><exclude domain="file"/><exclude domain="database"/>
    <exclude domain="sharedpref"/><exclude domain="external"/>
  </device-transfer>
</data-extraction-rules>
```

- `res/xml/locales_config.xml`: per-app language in system settings (Android 13+).

```xml
<locale-config xmlns:android="http://schemas.android.com/apk/res/android">
  <locale android:name="en"/><locale android:name="ar"/>
</locale-config>
```

- `res/values/strings.xml` → `<string name="app_name">App</string>`, and `res/values-ar/strings.xml` → the Arabic name. Every language gets its own launcher label.
- **Cleartext, debug only.** In `src/debug/AndroidManifest.xml` put `<application android:usesCleartextTraffic="true" tools:ignore="UnusedAttribute"/>` with the `tools` namespace. Release stays HTTPS-only.
- **Edge-to-edge** (enforced from Android 15): `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` in `main()`, transparent system bars through `AppBarTheme.systemOverlayStyle`, and `SafeArea` where content meets the bars.
- **Predictive back:** `enableOnBackInvokedCallback="true"`. Use `PopScope` (never `WillPopScope`).
- **Adaptive icon:** background colour plus a foreground with ~16 % inset; add a monochrome layer for themed icons (Android 13+) when the brand allows.

---

## 2. iOS

### `Info.plist`: the keys to set

| Key | Value |
|---|---|
| `CFBundleDisplayName` | Home-screen name. Localise it in `InfoPlist.strings` per language (`ar.lproj/InfoPlist.strings`: `"CFBundleDisplayName" = "…";`) |
| `CFBundleLocalizations` | `en`, `ar`, … (otherwise system dialogs stay English) |
| `UIApplicationSceneManifest` | Keep the scene manifest Flutter 3.50 generates (`FlutterSceneDelegate` / `SceneDelegate`, `UISceneStoryboardFile = Main`). iOS 27 traps on launch without it |
| `UILaunchStoryboardName` | `LaunchScreen` (generated by `flutter_native_splash`) |
| `UISupportedInterfaceOrientations` / `~ipad` | All, or per the orientation policy (responsive.md §4) |
| `NS…UsageDescription` | One per permission, describing the *user's* benefit, and localised: Camera, PhotoLibrary (not needed with PHPicker), LocationWhenInUse, Microphone, FaceID |
| `ITSAppUsesNonExemptEncryption` | `false` when the app uses only HTTPS/OS crypto (skips the export question on every upload) |
| `UIBackgroundModes` | `remote-notification` only with push. Add `location` only for real background tracking, and justify it to review |
| `MapsApiKey` | `$(MAPS_API_KEY)` from a git-ignored xcconfig (§4) |
| `LSApplicationQueriesSchemes` | Only the schemes the app checks with `canLaunchUrl` (`tel`, `mailto`, `comgooglemaps`, `waze`, `whatsapp`) |

`ATS` stays default (HTTPS only). A dev host over http gets an `NSExceptionDomains` entry **only in a Debug-only plist or xcconfig**, never `NSAllowsArbitraryLoads`.

### AppDelegate (Flutter 3.50 UIScene template)

```swift
import Flutter
import UIKit
// import GoogleMaps   // only with google_maps_flutter

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // if let key = Bundle.main.object(forInfoDictionaryKey: "MapsApiKey") as? String, !key.isEmpty {
    //   GMSServices.provideAPIKey(key)
    // }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
```

### Other iOS settings

- **Deployment target:** iOS 15 by default (or what the plugins need). Set it in `Podfile` (`platform :ios, '15.0'`) **and** in Xcode.
- **Capabilities:** Push Notifications plus Background Modes → Remote notifications (with push). Associated Domains `applinks:<domain>` (with deep links). Sign in with Apple, if social login offers Google, because the store requires it.
- **Privacy manifest** `ios/Runner/PrivacyInfo.xcprivacy`: list the required-reason APIs the app uses (UserDefaults → `CA92.1`, file timestamps, system boot time, disk space) and the data it collects. Plugins ship their own; the app's own list must match the App Store privacy labels.
- **Keychain:** `flutter_secure_storage` with `IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device)`, so tokens never sync to iCloud or migrate to another phone.
- **Signing:** automatic signing with the client's Team ID. CI compiles with `--no-codesign` until TestFlight is wanted (ci-cd.md §4).
- Launch every change under `ios/Runner/` on a simulator before it ships.

---

## 3. Firebase (push, crash reporting)

- Run `flutterfire configure` for the project with the final bundle IDs. It writes `firebase_options.dart`. That file holds API keys that are *identifiers, not secrets*, but a public repo still keeps it out (generate it in CI from a secret) and restricts the keys (§4).
- `google-services.json` and `GoogleService-Info.plist` are **git-ignored**. CI writes them from base64 secrets before the build.
- iOS push needs the APNs **.p8 key** uploaded to Firebase → Cloud Messaging. Ask the client for it, or for access to the Apple account.
- Android 13+ needs `POST_NOTIFICATIONS`, requested at a meaningful moment (after the first order), never on the first launch.
- App Check (free; Play Integrity / App Attest) protects Firebase backends from scripted abuse.

## 4. Maps keys

**Google Maps:**

1. Ask for or create **two keys**: Android and iOS.
2. Restrict each one:
   - Android key: *Android apps*, with the package name plus the SHA-1 of the **upload** key and the **Play App Signing** key. Add the debug SHA-1 only to a separate dev key.
   - iOS key: *iOS apps*, with the bundle ID.
   - API restriction: *Maps SDK for Android/iOS* only.
3. Keep the keys out of git:
   - Android: `MAPS_API_KEY=` in `android/local.properties` locally, or an env var in CI, read through `manifestPlaceholders` (§1).
   - iOS: `ios/Flutter/Secrets.xcconfig` (git-ignored) with `MAPS_API_KEY = …`. Add `#include? "Secrets.xcconfig"` at the top of `Debug.xcconfig` and `Release.xcconfig`. `Info.plist` has `MapsApiKey = $(MAPS_API_KEY)`. CI writes the file from a secret.
4. Places, Directions and Geocoding are **paid web services**. Call them from the backend (which holds the key) and never from the app.

**Free route:** `flutter_map` + OpenStreetMap tiles. Follow the tile usage policy: show attribution, set a real `userAgentPackageName`, no heavy prefetching. For production volume, use a free-tier tile host or the backend's own tiles.

**Location permission:** ask *when in use* only, at the moment it's needed, with a rationale screen before the system dialog. Ask for background location only for live driver tracking, with a foreground service notification on Android (`FOREGROUND_SERVICE_LOCATION`).

## 5. Store-facing configuration

- **Version:** `pubspec.yaml` `version: x.y.z+n`. CI overrides `n` with the run number (it always grows).
- **App name, icon and splash** match the brand.
- **Screenshots** come from the gallery tests at store sizes.
- **Play Data safety** and **App Store privacy labels** are filled from the same list as the privacy manifest.
- **Account deletion:** both stores require an in-app path when the app has accounts. It needs a backend endpoint; ask for one at kickoff if the API lacks it.
