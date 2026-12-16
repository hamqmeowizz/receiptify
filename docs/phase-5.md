# Phase 5 review — 12 December 2026

## Implemented

The middle reference screen is implemented using the approved ivory/lime/ink
palette, local Archivo Black/DM Sans fonts, hard-shadow outlined Cancel button,
and supplied `assets/images/mascot_scanning.png`. The artwork is registered in
`pubspec.yaml` and remains unchanged. The running mascot is not used here.

The layout includes centered italic Extracting, a large scanning mascot, four
rounded black corner brackets, an animated lime line with a subtle glow,
sequential black/lime dots, Reading your receipt…, and This may take a moment.
There are no progress percentages or fabricated receipt fields. Cancel remains
outside the scrolling content so it is accessible on short screens and with
enlarged text.

The illustration has one controller shared by the scan, float, and dots. Its
2.4-second cycle moves the scan smoothly down and back with a cosine curve.
The mascot floats only three logical pixels either way. Static image/corners
have repaint boundaries, the line paints directly from the animation, and only
the floating transform and dots rebuild each frame. The entire screen does not
rebuild on animation ticks. The line is painted last, in front of the mascot,
with its glow clipped inside the scanning frame.

Reduced motion stops the controller and displays a static centered scan line,
still mascot, black/lime/black dots, and the same loading copy. Preference
changes while processing do not restart the request. Controllers are stopped
on exit and disposed with the screen.

## Preview refinement

Only Preview layouts below 700 logical pixels of available SafeArea height
receive the compact treatment. The image height uses 42% of available height
instead of 46%, with a 200-pixel minimum instead of 240. The top padding and
section gaps reduce from 20 to 16, and the action gap from 16 to 12.

Both actions are fully visible at the emulator's native 360×640 size at default
text scale. `BoxFit.contain`, the full selected image, touch targets, scrolling,
zoom viewer, and enlarged-text behavior remain. Regular Preview sizing and
spacing are unchanged and have a regression test.

## Processing contract and workflow

The flow is Home → Camera/Gallery → Preview → Processing → existing Preview.
Preview passes the exact current `ReceiptImage` object and prevents duplicate
extraction while a Processing route is active. On completion it displays exactly
`Processing simulation complete.` The same Preview state and image remain, with
the original bytes available for later phases.

`ReceiptProcessingService` is an injectable interface. Its `start(image)` returns
a `ReceiptProcessingOperation` with `result` and `cancel()`. The result is only a
completion/cancellation/failure status; no receipt information is invented.
Only `MockReceiptProcessingService` owns the configurable three-second Timer.
Neither the UI nor the interface contains that delay, so a future asynchronous
API implementation can replace the mock without inheriting it.

Cancel and Android Back synchronously stop animation and invalidate the current
operation. The mock cancels its timer and settles as cancelled. The UI also
guards mounted/settled/current-route state, protecting navigation even if a
future adapter cannot abort and later returns a response. There is no success
message on cancellation, no second navigation, and the user can retry. Disposal
also cancels pending work. Service failures return safely to Preview with a
retry message while retaining the receipt.

No new dependencies, platform permissions, Base64 handling, network requests,
AI extraction, Review Details, Receipt Summary, Settings work, launcher changes,
or unrelated-project changes were introduced.

## Automated verification

- `dart format lib test`: completed; 33 Dart files checked/formatted.
- `flutter analyze`: no issues.
- `flutter test`: **100 tests passed**.
- `flutter build apk --debug`: successful.
- The existing 74 tests remain. Extraction assertions in the existing image-flow
  tests now exercise Processing and its completion instead of the Phase 4 toast.
- Four new mock-service tests verify the three-second boundary, timer cleanup,
  idempotent cancellation, configurable mock duration, and independent retries.
- Twenty-two new widget tests cover exact image identity and bytes, correct
  scanning-asset decoding, navigation/completion, Cancel, Android Back, rapid
  repeated callbacks, immediate retries, late responses after either exit,
  same-turn completion/cancellation races, safe disposal, and service failures.
- Animation tests verify scan reversal, float/dot updates, a stable heading widget
  across ticks, reduced motion, live preference changes, and zero transient
  callbacks after cancellation/disposal.
- Layout tests keep Cancel visible with 200% text at 320×568, 360×640, 393×852,
  430×932, 800×1024, and landscape 640×360. No overflow exceptions occurred.
- Preview tests verify both actions fit on a short screen, preserve containment,
  and retain the regular layout's approved image height/button spacing.

Tests use the existing fictional fixture and injected controllable operations.
They explicitly model operations that ignore cancellation and complete later,
including while a newer retry is active. Those responses do not navigate or
show stale success.

## Actual emulator verification

The final APK was built, installed, and launched on Flutter_API35, Android 15 /
API 35. The real Android gallery picker selected the existing fictional Campus
Print Shop receipt. No real purchase or personal image was used.

Verified on the actual emulator:

1. Both Preview actions fit on its original 360×640 logical display.
2. Extract details opens the scanning screen with the supplied asset loaded.
   Captured frames show different scan positions, changing dots, foreground
   scan line/glow, and the persistent Cancel control.
3. The approximately three-second simulation returns to Preview with the
   original receipt visible and the exact completion message.
4. Cancel returns immediately without a completion message.
5. An immediate retry can be cancelled with Android Back without a success
   message or replaying Splash.
6. A further retry remains in Processing beyond the previous attempts' original
   deadlines, then completes normally. Cancelled attempts do not interrupt it.
7. Regular 393×852 screenshots were captured using a temporary display override.
   The emulator's original display size was restored afterward.

The [screen recording](recordings/phase5-processing.mp4) captures
the actual small-screen cancellation, Back, retry, and success sequence. Its
MP4 metadata reports 10.74 seconds and the file is about 2 MB. It is unmodified;
the Android recorder was allowed a 12-second wall-clock capture window.

Automated cancellation races and API-like late responses use injected futures;
actual-device verification uses the default mock's cancellable timer. Reduced
motion and 200% text were verified by widget tests rather than changing global
emulator accessibility settings.

## Review artifacts

- [Small Processing screen](screenshots/phase5/processing-small.png)
- [Regular Processing screen](screenshots/phase5/processing-regular.png)
- [Refined small Preview](screenshots/phase5/preview-small.png)
- [Unchanged regular Preview](screenshots/phase5/preview-regular.png)
- [Completed simulation](screenshots/phase5/simulation-complete-small.png)
- [Processing, Cancel, Back, retry, and completion recording](recordings/phase5-processing.mp4)

Additional temporary verification frames are under `build/phase5-verification`.

## Visual differences and remaining limits

- The supplied scanning PNG's exact face, proportions, and linework are retained;
  they differ slightly from the illustration within the reference screenshot.
  Its transparent margins are accommodated with aspect-preserving scaling.
- The app uses the specified flat ivory/lime colors rather than the mockup's
  paper texture and lighting. The scan has a subtle lime halo, while other
  neo-brutalist surfaces retain their solid unblurred shadows.
- Android system bars differ from the reference's iPhone frame and chrome.
  Spacing adapts to available height. Enlarged text/landscape content scrolls
  while Cancel stays visible.
- Completion intentionally returns to Preview for this phase; Review Details
  is not implemented. The mock performs no actual processing of the image.
- iOS builds and physical-device performance remain unverified on Windows.
  Earlier camera/permission/lost-picker device limitations remain documented in
  Phase 4; their implementation is preserved.
- The existing Java native-access build warning remains non-blocking.

## File manifest

Created:

```text
lib/services/receipt_processing_service.dart
lib/screens/processing/processing_screen.dart
lib/widgets/receipt_scanning_illustration.dart
test/receipt_processing_service_test.dart
test/processing_screen_test.dart
test/support/controlled_processing_service.dart
docs/phase-5.md
docs/screenshots/phase5/preview-small.png
docs/screenshots/phase5/preview-regular.png
docs/screenshots/phase5/processing-small.png
docs/screenshots/phase5/processing-regular.png
docs/screenshots/phase5/simulation-complete-small.png
docs/recordings/phase5-processing.mp4
```

Modified:

```text
pubspec.yaml
lib/app.dart
lib/core/constants/app_assets.dart
lib/core/constants/design_tokens.dart
lib/screens/home/home_screen.dart
lib/screens/preview/preview_screen.dart
lib/widgets/neo_button.dart
lib/widgets/receiptify_icon.dart
test/receipt_flow_test.dart
README.md
```

The already-supplied `assets/images/mascot_scanning.png` is registered, with no
changes to its contents. Home changes only forward the injected processing
service. SecondaryButton's optional label style preserves all existing defaults;
Processing uses it for italic Cancel. Package versions, native permissions,
previous branding/assets, and other projects are unchanged.
