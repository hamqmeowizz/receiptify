# Phase 4 review — 12 December 2026

## Implemented features

Home's camera/gallery buttons now open the real native pickers through
`image_picker`. One image can be selected at a time. Picker calls are gated in
both the UI and service, and controls expose their disabled state while busy.
Cancellation returns silently to Home or retains the previous Preview image.
Settings, Splash, Home styling, branding, fonts, and existing animations remain
unchanged.

Preview uses the approved middle-screen composition: outlined back control,
italic heading, rounded hard-shadow image card, lime scan corners, centered
focus question, supporting text, lime Extract details, and ivory Retake/Change.
Images use `BoxFit.contain`, including portrait, landscape, and long receipts.
The source determines whether replacement reopens camera or gallery. Successful
replacement updates the current route; it does not push another Preview.

Tapping the image opens `InteractiveViewer` with pinch zoom, panning, up to 6×
magnification, and a fixed close control. Double-tap toggles between 2.5× and
the original fit. Route fades and branded error-dialog transitions respect
reduced motion. Preview restores its own dark system-bar icons after leaving
the dark enlarged viewer.

Extract details shows exactly `Receipt ready for extraction.` The validated
`ReceiptImage` remains in Preview and exposes `readBytes()` for Phase 5. No
processing/review screen, extraction result, Base64 conversion, network request,
authentication, or API/backend integration was added.

## Image handling and errors

`ReceiptImageService` separates selection/recovery/validation from widgets and
is injectable for tests. Its native adapter leaves image quality and dimensions
at their original values and disables full metadata requests. The original
file is validated with a small decoded frame, without rewriting it. Codec,
descriptor, and buffer resources are disposed after validation.

Android lost-result retrieval runs once when Home first mounts. A temporary
marker stores only `camera` or `gallery`, enabling the correct replacement
action after a process restart. If Android has purged that marker, recovery
safely defaults to gallery. The marker is cleared after completion; no selected
image is promoted to permanent storage. Original gallery files are never
deleted. The app does not log paths, image bytes, or receipt contents.

Reusable neo-brutalist error dialogs cover camera/photo denial or restriction,
camera unavailability, unsupported/corrupt data, image loading failure, and
unexpected picker failure. Permission errors explain device settings and offer
the alternative source. Other failures offer retry/reselection. A rendering
failure also disables extraction until an image is successfully replaced.

## Dependencies and permissions

- Added direct dependency: `image_picker: ^1.2.4`, resolved to **1.2.4**.
- Its required platform adapters, lifecycle/file-selector support, and other
  transitive dependencies are recorded in `pubspec.lock`.
- Android: no broad storage/photo permissions, legacy storage mode, camera
  permission, or microphone permission added. The installed debug APK's
  requested permissions are the existing INTERNET permission for Flutter
  debugging and AndroidX's app-scoped receiver permission.
- iOS: added `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription`.
  No microphone description is needed because this phase takes still photos.
  The existing iOS deployment target of 15.0 is retained.
- `requestFullMetadata: false` avoids requesting unnecessary photo metadata.

These choices follow the [official image_picker setup and recovery guidance](https://pub.dev/packages/image_picker).

Windows host setup initially reported missing symlink privileges while preparing
desktop plugin scaffolding. Generated Windows/Linux plugin junctions were
created inside this project, and `flutter pub get` then passed. No global Flutter
configuration, Windows Developer Mode, or SDK setting was changed. These
junctions live in ignored `flutter/ephemeral` directories; a clean checkout on a
Windows host still needs normal Flutter plugin-link support or equivalent local
junction preparation. Desktop camera support is outside this mobile phase.

## Automated verification

- `dart format lib test`: completed, 27 Dart files checked/formatted.
- `flutter analyze`: no issues.
- `flutter test`: **74 tests passed**.
- `flutter build apk --debug`: successful.
- Existing 28 Home/Splash tests remain, with the two former camera/gallery
  placeholder assertions updated to silent-cancellation assertions and injected
  services. Startup/reduced-motion tests allow the asynchronous recovery check
  to complete without adding elapsed animation time.
- Added 20 native-adapter tests covering original quality/bytes, cancellation,
  concurrency, mapped platform errors, missing/corrupt files, Android recovery,
  source retention, one-result handling, and Android-only retrieval.
- Added 26 widget-flow tests covering selection, cancellation, replacement,
  duplicate prevention, route/back behavior, all six branded failure categories,
  retry through another source, rendering failure, pinch/pan/double-tap/close,
  large text, and portrait/landscape/long image decoding.
- Responsive Preview checks: 320×568, 360×640, 393×852, and 640×360, including
  200% text and scrolling to both actions. Existing Home tablet checks remain.

The tests inject/fake native picker responses; they do not claim physical-device
camera, permission, or OS low-memory behavior.

## Actual emulator verification

Tested the built APK on **Flutter_API35**, Android 15 / API 35. Its original
360×640 logical display was used for small-screen checks; a temporary 393×852
display was used for regular-layout screenshots, then restored.

Verified using actual native activities and image files:

1. Home opened Android Photo Picker; selecting the fictional Campus Print Shop
   PNG returned to Preview and displayed the whole image.
2. Change photo reopened the native picker. Cancelling with Android Back
   preserved the previous receipt without an error.
3. A successful native replacement changed the portrait receipt to a fictional
   landscape receipt in the same Preview. One Back returned directly Home.
4. Take photo opened the native Camera2 capture activity. A capture was accepted
   and returned to Preview with the correct Retake photo label.
5. Retake reopened the camera. Cancelling preserved the previous capture.
6. The enlarged viewer opened, double-tap zoomed, dragging panned, and Close
   returned to Preview. Pinch itself is verified by the automated two-pointer
   widget gesture, rather than a physical multi-touch device.
7. Android Back returned to Home without replaying Splash. Both Preview actions
   remained reachable on the original small viewport by scrolling.
8. Extract details showed exactly `Receipt ready for extraction.` without
   opening another screen. The final app process's Flutter/AndroidRuntime error
   log was empty. Closing the dark viewer restored Preview's dark status icons.

The camera input is the emulator's synthetic scene, not a real physical receipt.
The fictional gallery fixtures contain no real purchase or personal information.

## Limits and visual differences

- iOS configuration is present; iOS builds, native camera/photo permission flows,
  and real-device HEIC handling require macOS/Xcode and an iOS device.
- Permission denial, unavailable camera, corrupted images, and lost-data results
  were verified using automated injected/native-adapter failures.
- A synthetic process-kill check was attempted while Photo Picker was open.
  The emulator closed the pending picker without returning a recoverable result.
  Relaunch reached Home without a crash, but this does **not** verify recovery
  from real OS-driven activity reclamation. That case remains a device check.
- Camera sharpness/receipt-text quality needs a physical-device test. No resize
  or compression is applied by Receiptify.
- Selected paths are session-local temporary picker files. Durable receipt
  history/storage is intentionally outside this phase.
- The preview uses real selected content, so its letterboxing differs by image.
  The fictional fixture replaces the mockup's photographed crumpled receipt.
  The required supporting sentence adds content below the focus question.
  Small screens scroll; regular screens show the complete composition.
- Small_Phone was not used; its prior ADB issue did not block Flutter_API35.
- The existing non-blocking Java native-access warning remains.

## Screenshots

- [Regular Preview](screenshots/phase4/preview.png)
- [Enlarged viewer](screenshots/phase4/viewer.png)
- [Zoomed viewer](screenshots/phase4/viewer-zoomed.png)
- [Small Preview](screenshots/phase4/preview-small.png)
- [Small Preview after scrolling](screenshots/phase4/preview-small-scrolled.png)
- [Actual camera capture in Preview](screenshots/phase4/preview-camera-small.png)
- [Successful landscape replacement](screenshots/phase4/preview-landscape-small.png)

These are unmodified emulator captures. Additional temporary verification frames
are under `build/phase4-verification/`.

## File manifest

Created:

```text
lib/models/receipt_image.dart
lib/models/receipt_image_failure.dart
lib/services/receipt_image_service.dart
lib/core/theme/receipt_route.dart
lib/screens/preview/preview_screen.dart
lib/screens/preview/receipt_image_viewer.dart
lib/widgets/receipt_photo.dart
lib/widgets/receipt_error_dialog.dart
test/receipt_image_service_test.dart
test/receipt_flow_test.dart
test/support/fake_receipt_image_service.dart
test/fixtures/receipt_demo.png
test/fixtures/receipt_landscape.png
test/fixtures/receipt_long.png
docs/phase-4.md
docs/screenshots/phase4/*.png
```

Modified:

```text
pubspec.yaml
pubspec.lock
lib/app.dart
lib/core/theme/app_theme.dart
lib/screens/home/home_screen.dart
lib/widgets/neo_button.dart
lib/widgets/receiptify_icon.dart
ios/Runner/Info.plist
test/home_screen_test.dart
test/splash_screen_test.dart
README.md
```

Flutter also regenerated the iOS/macOS/Windows/Linux plugin registrants and
Windows/Linux plugin CMake lists, plus ignored local plugin metadata and build
output. Native Android manifest permissions and launcher icon assets were not
changed. All work remains inside `receiptify`.
