# Receiptify

**ITT632 Mobile Computing ? Receipt Field Extractor ? Flutter frontend**

Receiptify lets users photograph or select one receipt, review its fields,
correct missing values and see a confirmed summary. The approved neo-brutalist
interface uses lime/ivory surfaces, black outlines, hard shadows, local Archivo
Black/DM Sans fonts and expressive receipt mascots.

The frontend workflow is complete. **Extraction and connection testing are
simulated.** No image is analysed or server contacted. Settings uses dummy
credentials in memory. See the [backend integration guide](docs/BACKEND_INTEGRATION_GUIDE.md).

## Implemented features

- Branded startup and custom Android legacy/round/adaptive and iOS launcher assets.
- Real native camera capture and single-image gallery selection.
- Full-image Preview, source-aware replacement and pinch/pan/double-tap viewer.
- Animated, cancellable processing simulation and safe retry/error recovery.
- Editable merchant, date, currency, total and receipt number; strict validation,
  missing-field warnings and unsaved-change protection.
- Summary, Back/edit/reconfirm and fresh scans without previous receipt data.
- Session Settings, masked/revealable dummy token, validation and simulated checks.
- Connection, timeout, authentication and unreadable-response screens.
- SafeArea, keyboard handling, scrolling, 200% text regression coverage and
  reduced-motion alternatives. No scenario controls in the normal UI.

## Technology and dependencies

Developed with **Flutter 3.47.8 stable / Dart 3.13.7**. Android is the primary
target. iOS configuration is preserved; compilation/device testing requires
macOS/Xcode and has not been performed on this Windows machine.

| Dependency | Purpose |
| --- | --- |
| Flutter SDK | Widgets, animations, painting and mobile support |
| image_picker **1.2.4** | Native camera/gallery and Android lost-result recovery |
| flutter_test (SDK, development) | Service/widget/workflow tests and asset generators |
| flutter_lints **^6.0.0** (development) | Analysis rules |

Exact transitive versions are in pubspec.lock. No networking, database, runtime
font, state-management or launcher-generation package is installed. Local font
files and original OFL licences are included under assets/fonts/.

## Installation and Android emulator setup

1. Install the compatible Flutter SDK, Android Studio/SDK and Android build tools.
   Run flutter doctor and resolve Android toolchain issues.
2. Extract Receiptify_Frontend.zip and open its receiptify folder. Do not copy
   machine-specific local.properties, .dart_tool or build caches from elsewhere.
3. Run flutter pub get. On Windows, plugin symlinks require Developer Mode or
   suitable shell privileges. No Flutter/global configuration upgrade is needed.
   If this host blocks symlinks, after the first pub get attempt run
   `powershell -File tool/prepare_windows_plugin_links.ps1`, then rerun
   `flutter pub get`. This optional helper creates ignored project-local
   junctions from generated plugin metadata; it changes no global settings.
4. Create an API 35 phone in Android Studio Device Manager. The development AVD
   is named Flutter_API35; use your actual emulator name and device ID.

```powershell
flutter --version
flutter doctor
flutter pub get
flutter emulators
flutter emulators --launch Flutter_API35
flutter devices
flutter run -d emulator-5554
```

Camera input on the emulator is synthetic. A physical device is needed to assess
receipt sharpness. iOS camera/photo purpose strings are already configured.

## Test and build

```powershell
dart format lib test tool
flutter analyze
flutter test
flutter build apk --debug
```

Normal entry point: lib/main.dart. APK output:
build/app/outputs/flutter-apk/app-debug.apk. The handover copy is
Receiptify_Demo.apk. [Phase 10](docs/phase-10.md) records final results and limits.
Tests include adapters, validation, complete flows, cancellation/late responses,
Settings/errors, repeated taps, multiple receipts, navigation, image retention,
keyboard/layout and reduced motion. Injected picker tests are distinct from
actual emulator QA.

## Mock scenarios and fictional images

Normal extraction returns fictional Campus Print Shop, 2026-11-20, MYR 7.40,
with a missing receipt number. For a coherent demo, select
[test/fixtures/receipt_assignment.png](test/fixtures/receipt_assignment.png) and
correct its number to CPS-1024. Copy the fixture to the emulator Pictures folder
and make it available in Android Photo Picker. No personal receipt is needed.
The mock output is independent of photo contents; mock indicators stay visible.

```powershell
# Assignment A/B/C/D/E; B omits total.
flutter run -d emulator-5554 -t tool/review_scenarios.dart --dart-define=RECEIPTIFY_MOCK_SCENARIO=B

# First extraction fails; retry succeeds.
flutter run -d emulator-5554 -t tool/error_scenarios.dart --dart-define=RECEIPTIFY_ERROR=connection

# Consecutive fictional Malaysian scenarios.
flutter run -d emulator-5554 -t tool/mock_workflows.dart --dart-define=RECEIPTIFY_RECEIPTS=supermarket,restaurant,missing_total,missing_merchant,missing_date,long,invalid

# Restore the ordinary application.
flutter run -d emulator-5554
```

Error keys: connection, timeout, authentication, unreadable, success.
Add --dart-define=RECEIPTIFY_REPEAT_ERROR=true to repeat errors.
--dart-define=RECEIPTIFY_CONNECTION_TEST=failure selects Settings failure;
timeout/authentication also work; success is default. Sequence keys also include
missing_number, connection, timeout and authentication. Each processing attempt,
including cancellation, consumes one outcome; the final outcome repeats.

```powershell
# Reproducible SDK-only developer asset generators:
flutter test tool/generate_demo_receipts.dart
flutter test tool/generate_launcher_icons.dart
```

The icon generator preserves the supplied receiptify_icon.png and Splash.
See [fixture notes](test/fixtures/README.md) and [Phase 9](docs/phase-9.md).

## Project structure

```text
lib/
  main.dart, app.dart  Composition, startup and session settings
  core/               Theme, tokens, validation and settings scope
  models/             Image, extracted/confirmed receipt, settings/errors
  services/           Picker/processing/check contracts and isolated mocks
  screens/            Splash, Home, Preview/viewer, Processing, Review,
                      Summary, Settings and errors
  widgets/            Reusable controls, forms, mascots and dialogs
assets/               Supplied PNGs, local fonts and font licences
android/, ios/        Mobile platform projects
 test/                Automated tests, fakes and fictional image fixtures
 tool/                Developer scenarios and deterministic asset generators
 docs/                Phase reports, integration guidance and evidence
```

## Screenshots and demonstration

Actual Flutter_API35 captures, with fictional/demo-only data:

| Home | Review | Summary |
| --- | --- | --- |
| ![Home](docs/screenshots/final/home.png) | ![Review](docs/screenshots/final/review.png) | ![Summary](docs/screenshots/final/summary.png) |

[All final screens](docs/screenshots/final/README.md) ?
[Complete demonstration](docs/recordings/Receiptify_Demo.mp4) ?
[QA report](docs/phase-10.md) ? [Handover checklist](docs/HANDOVER_CHECKLIST.md).

## Backend status and known limitations

Inject live implementations of ReceiptProcessingService and ConnectionTestService
once the backend contract is agreed. The [integration guide](docs/BACKEND_INTEGRATION_GUIDE.md)
identifies exact classes, image-byte access, parsing/error mapping, cancellation,
state ownership and credential-security responsibilities.

- No OCR/AI/API/Base64, database, persistent credentials, accounts or receipt history.
- Settings reset at session end; receipt state is scan-local and picker cache can expire.
- Extracted total uses nullable double; confirmed total is an exact decimal string.
  Agree backend precision before parsing responses.
- Currency checks three-letter format, not a currency catalogue.
- iOS builds, physical camera quality, TalkBack and actual OS low-memory recovery
  remain device work. Desktop/web scaffolds are retained, outside supported QA.
- Small_Phone and native accessibility evidence are reported separately from
  automated checks in the final report.
- APK uses debug signing and sample com.example.receiptify identity. Production
  signing, permissions, identity and store release remain future work.

Group names, student IDs and lecturer details were not supplied and are not
invented. Phase reports 2?10 preserve the development history; no Phase 1 report
was present. Historical raw recordings are retained in the working project;
only the final demonstration is included in the clean source package.
