# Phase 3 review — 12 December 2026

## Changes

The startup splash uses the supplied, unchanged transparent mascot on the
existing lime background, with the existing heavy italic Archivo Black wordmark
underneath. The composition is centered within SafeArea and scales down as a
unit on short/landscape screens. There are no buttons, extra text, spinners,
new packages, or launcher icon changes.

Flutter's built-in animation tools provide a single gentle mascot scale
overshoot (92% → 102% → 100%) and a fading, upward-sliding wordmark. The entrance
lasts 1,550 ms, and the Home fade lasts 250 ms. Asset decoding starts the
animation; there are no timers or simulated loading waits. Native process/engine
initialization time precedes the animation and depends on the device/build.

Reduced motion displays the branding without movement, then opens Home as soon
as the mascot is ready. Changes to reduced motion during startup finish the
animation and transition immediately. Startup state and the Home fade use two
small controllers, both disposed with their widgets.

Home replaces the startup content on the same root route. Splash is disposed
after the fade, and is absent from navigation history. Back leaves the app;
resuming its existing process returns to Home. No camera, gallery, service,
backend, or additional product screens have been implemented.

## Home refinement

Only layouts with less than 700 logical pixels of available SafeArea height
use the compact treatment:

- Hero aspect ratio changes from 1.42 to 1.6, making it about 11% shorter.
- Section gaps become 16 logical pixels, the top inset becomes 16, and the
  gap between action buttons becomes 12.
- The same widgets, fonts, colors, touch targets, scroll view, and accessibility
  text behavior are retained.

At the native 360×640 emulator size, both action buttons now fit fully without
scrolling at the default text size. The tip banner remains reachable by
scrolling. Regular 393×852 layouts keep the approved ratio, spacing, and content.

## Native startup

Android's legacy launch drawables, launch/normal themes, and system bar colors
use `#C1FA52`. Android 12+ resources explicitly set the same splash background
and a transparent splash-only drawable, preventing a separate launcher-icon
splash before the Flutter branding. Launcher icon assets are unchanged.
Day and night launch themes inherit the same branding. The iOS storyboard's
launch background is also lime; its native build remains unverified on Windows.

Implementation references:
[Flutter Android launch screens](https://docs.flutter.dev/platform-integration/android/splash-screen)
and [Android SplashScreen attributes](https://developer.android.com/develop/ui/views/launch/splash-screen).

## Verification

- `dart format lib test`: completed, 16 Dart files formatted.
- `flutter analyze`: no issues.
- `flutter test`: all 28 tests passed (the 15 Phase 2 tests, two new Home layout
  tests, and 11 splash/startup tests).
- `flutter build apk --debug`: successful.
- APK installed and cold-launched on Flutter_API35, Android 15 / API 35,
  360×640 logical pixels.
- Real startup frames show the native lime background, Flutter entrance, and
  Home. No separate icon splash or white/black launch flash was observed in the
  captured app frames.
- Both Home action buttons are fully visible. The supplied mascot loads on
  both Splash and Home. No Flutter/AndroidRuntime errors were logged for the
  running app process.
- Android Back returned to the launcher. Reopening retained the same process
  and resumed Home without replaying Splash.
- Widget tests cover splash timing, reduced motion at startup and during the
  entrance, root navigation/pop behavior, background/resume, asset decoding,
  safe disposal, and overflow at small, medium, landscape, and tablet sizes.
- Existing Home tests still cover all three placeholder actions, press/cancel,
  button semantics/touch sizes, mascot motion, and 200% accessibility text.

Small_Phone was launched, then cold-booted without loading/saving a snapshot.
Its ADB transport remained `unauthorized`, preventing installation and tests.
Window activation also timed out during inspection. Its data was not wiped and
its security settings were not changed. The instance started for this task was
closed. Small_Phone requires manual ADB authorization before device-specific
verification can be completed. Its configured 360×640 logical viewport is also
covered by the working Flutter_API35 emulator and widget tests.

The existing Java native-access warning remains non-blocking.

## Screenshots and reference limits

- [Splash on Flutter_API35](screenshots/phase3/splash-api35.png)
- [Updated compact Home on Flutter_API35](screenshots/phase3/home-api35.png)

These are unmodified captures from a real cold startup. The sampled frame
sequence is available locally under `build/phase3-verification/api35-startup/`.

No separate Phase 3 splash reference image was attached in this turn. The
composition therefore follows the written specification and approved branding;
exact comparison against the intended splash mockup is pending that image.
Android system bars differ from iPhone mockup chrome. The supplied asset's
transparent margins, decorative dots, and synthesized italic wordmark are
retained. Only short Home layouts change; regular Home appearance is preserved.

## File manifest

Created:

```text
lib/screens/splash/splash_screen.dart
test/splash_screen_test.dart
android/app/src/main/res/values/colors.xml
android/app/src/main/res/values-v31/styles.xml
android/app/src/main/res/drawable/splash_empty.xml
docs/phase-3.md
docs/screenshots/phase3/splash-api35.png
docs/screenshots/phase3/home-api35.png
```

Modified:

```text
lib/app.dart
lib/core/constants/design_tokens.dart
lib/screens/home/home_screen.dart
test/home_screen_test.dart
android/app/src/main/res/values/styles.xml
android/app/src/main/res/values-night/styles.xml
android/app/src/main/res/drawable/launch_background.xml
android/app/src/main/res/drawable-v21/launch_background.xml
ios/Runner/Base.lproj/LaunchScreen.storyboard
README.md
```

All changes remain inside `receiptify`. Package dependencies, launcher icons,
mascot artwork, typography, shared components, and other projects are unchanged.
