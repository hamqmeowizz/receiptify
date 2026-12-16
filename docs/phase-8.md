# Phase 8 — Settings and Error Screens

Completed on 12 December 2026 in `C:\FlutterProjects\receiptify`.

The existing structure and Phase 2–7 documentation were inspected before
implementation. The user-supplied [phase8_reference.png](../phase8_reference.png)
was inspected and used solely as a visual reference. It is not registered as an
asset, used as UI, or bundled in the APK.

## Settings

Home's existing gear now opens Settings through the same short route transition.
The screen follows the reference: outlined Back, italic heading, lime running
mascot banner, Service connection section, white outlined fields, an outlined
Test connection button and an italic lime Save settings button. Existing fonts,
tokens, reusable controls, hard shadows and press animation are reused.

- Service URL and dummy API token are required for saving or testing. URL
  validation checks a full HTTP(S) address, host and port, and rejects whitespace,
  embedded credentials, query strings and fragments in the base URL. Local
  addresses, explicit ports and base paths are supported. Validation makes no
  DNS or network request.
- Surrounding whitespace is trimmed on save; long values are retained in full.
  Invalid fields get inline messages and warning indicators, with scrolling and
  focus directed to the first invalid input.
- The token is masked initially and after saving, with an accessible show/hide
  action. Suggestions, autocorrection and personalized keyboard learning are
  disabled for the secret field. Feedback never echoes credentials, and the
  settings model redacts its diagnostic string. No token logging was added.
- Only dummy values were used in testing and captures: an `example.invalid`
  address and a demo token. There are no actual credentials in the implementation.
- `ServiceSettingsStore` is owned by the current app session and exposed above
  the Navigator through `ServiceSettingsScope`. Saving retains configuration
  across Settings visits and receipt scans. The store is cleared on app disposal;
  no preferences, file, database or credential-storage plugin is used.
- Actual unsaved changes trigger the existing branded discard dialog with a
  settings-specific message on header Back or Android Back. Visibility changes
  and equivalent surrounding whitespace do not count as edits.
- `ConnectionTestService` is injectable and cancellable. The mock owns its
  900 ms timer and can return success, connection failure, timeout or denied
  access. Testing does not save values implicitly. Loading text/spinner and
  explicit simulated success/failure feedback are provided. Reduced motion uses
  a static loading icon with the same clear message.
- Editing or leaving invalidates pending checks and cancels their operation.
  Generations, mounted/current-route checks and synchronous action guards reject
  late responses and duplicate test taps, including non-abortable adapters.
- SafeArea, scrollable content, drag-to-dismiss keyboard, Next/Done actions and
  controlled focus support short screens, keyboard insets and enlarged text.

Settings is optional: the existing mock extraction workflow still works with
both fields empty.

## Processing errors and navigation

The processing contract now includes typed `ReceiptProcessingFailure` values:
connection, timeout, authentication and invalid response. The mock can inject
each failure while retaining its existing cancellable three-second timer.
Normal `main.dart` still uses the successful mock outcome.

`ProcessingErrorScreen` provides the three branded presentations:

| Failure | Heading and actions |
| --- | --- |
| Connection / timeout | Can't reach server; Retry and Open settings; timeout-specific explanation |
| Invalid/unreadable response | Couldn't read receipt; lighting/clarity/all-four-corners advice; Try again and Change photo |
| Authentication | Access denied; token explanation; Open settings and Retry |

All use an ivory background, lime illustration panel, black status badge,
italic heading, friendly explanation and existing neo-brutalist controls. A
small Back control also supports returning directly to Preview on both mobile
platforms. Both action buttons stay outside the scrolling content so they remain
reachable on short screens and with large text.

Processing reports a typed failure back to the retained Preview and removes its
own route. Preview opens one error route. Retry closes that error and starts a
new operation with the **same ReceiptImage object**. Repeated failures do not
accumulate error screens. Opening Settings pushes above the error; returning
restores the same error and receipt. Header/system Back from an error returns
to the existing Preview, without processing again.

Change photo uses the existing gallery selection/replacement path. Cancelling
selection keeps the original receipt on Preview. Successful selection updates
that same Preview rather than creating another one. Picker failures retain
their existing branded recovery dialogs.

The previous cancellation, synchronous invalidation and stale-result protection
remain: a cancelled operation cannot open an error or Review later, pop a newer
route, or interfere with an immediate retry. Unexpected processing exceptions
and malformed completed outcomes without a receipt use the safe invalid-response
presentation, without exposing raw exception details.

Valid partial extraction data still opens Review. Missing fields—including all
five fields being marked unreadable in a valid typed result—remain manually
correctable there. They are not converted into a whole-response error.

## Mascots, animation and visual differences

Only running, scanning and success mascot assets are available. As permitted,
connection uses the existing running asset with an outlined disconnected icon;
extraction uses scanning with a question badge; authentication uses scanning with
a lock badge. The expressions consequently differ from the worried/confused
reference artwork. All references are separate aliases in `AppAssets`, ready to
replace when dedicated assets arrive. Existing PNGs were not altered.

The running mascot is used in Settings. Images use BoxFit.contain and retain
their original proportions. The shared light float remains within a few logical
pixels. New panels have a finite 350 ms fade/slide entrance. Reduced motion skips
the entrance and stops floating; controllers are disposed with their widgets.
No animation rebuilds the whole screen per frame, and no animation package was
added.

The reference's flat palette, outline/shadow treatment, rounded panels and font
styles are retained. Differences include temporary mascot/status combinations,
explicit simulation labels, validation/feedback banners, platform system bars
and the added error Back control. The extraction heading wraps like the reference.
Short screens scroll their content, and large text can wrap headings and buttons.
Previously approved screen layouts were not redesigned.

## Development-only scenarios

There are no debug scenario controls in the normal user interface. Use the
separate development entry point:

```powershell
flutter run -d emulator-5554 -t tool/error_scenarios.dart --dart-define=RECEIPTIFY_ERROR=connection
```

`RECEIPTIFY_ERROR` accepts `connection`, `timeout`, `authentication`, `unreadable`
or `success`. The first extraction fails and retry succeeds. Add
`--dart-define=RECEIPTIFY_REPEAT_ERROR=true` for repeated failures.

`--dart-define=RECEIPTIFY_CONNECTION_TEST=failure` injects a failing Settings
test; `timeout` and `authentication` are also supported, with success the default.
These outcomes are deterministic and independent of URL/token or photo contents.
No server is contacted and no real authentication occurs.

The final installed APK and launch were restored to `lib/main.dart`, using the
ordinary successful mock with no configuration requirement.

## Verification

| Check | Final result |
| --- | --- |
| `dart format lib test tool` | Passed |
| `flutter analyze` | Passed, no issues |
| `flutter test` | **209 passed**: all 153 earlier regressions retained/updated, plus 56 new tests |
| `flutter build apk --debug` | Passed with normal `lib/main.dart` |
| Normal debug install/launch | Passed on Flutter_API35 using `flutter run -d emulator-5554 --debug --no-resident` |
| Emulator | Confirmed Flutter_API35, Android 15/API 35, emulator-5554 |
| Regular viewport | 393×852 logical pixels, actual emulator captures |
| Small viewport | 360×640 logical pixels; Settings and all three error presentations captured |
| Large text / keyboard / long inputs | Automated 200% text and keyboard-inset cases at 360×640, 393×852 and 640×360; no overflow or clipped actions reported |
| Receipt preservation | Retry, Settings round trip, Back, replacement cancellation and source bytes checked |
| Native recovery | Connection error → Settings → simulated check → same error → Retry → Review → corrected CPS-1024 → Summary → Home |
| Native connection feedback | Simulated success and failure observed, using dummy values only |
| Native image replacement cancellation | Gallery cancellation returned to Preview with the original fictional receipt |
| Native original file | Device SHA-256 still matches the source assignment fixture after error/retry workflows |
| Runtime error log | No Flutter error entries returned by the final emulator log check |
| Display cleanup | Temporary override reset; physical 720×1280 at DPR 2 restored |

The native checks used the existing fictional Campus Print Shop assignment image.
The emulator used hardware text input; keyboard visibility/insets and long-input
geometry were explicitly exercised by the automated widget tests.

The 56 new tests comprise 11 service/validation tests, 17 Settings widget/workflow
tests and 28 processing-error tests. Coverage includes URL/empty validation,
redacted diagnostics, token visibility, memory retention/clearing, loading and
each connection-test result, unsaved changes, duplicate taps, service exceptions,
cancelled/obsolete tests, all processing failure types, both Back mechanisms,
image identity/bytes, Settings round trips, cancelled/successful replacement,
repeated retry, queued/late failures after cancellation or Back, valid partial
data, malformed outcomes, reduced motion and controller/ticker disposal.

[Full test log](phase-8-test-results.txt) ·
[Settings/service tests](phase-8-settings-test-results.txt) ·
[Error tests](phase-8-errors-test-results.txt) ·
[Normal debug build log](phase-8-build-results.txt).

## Screenshots and recording

These are direct, uncomposited emulator screenshots of actual Flutter widgets.
Regular captures are 786×1704 pixels; small captures are 720×1280 pixels.

| Requested state | Capture |
| --- | --- |
| Settings | [01](screenshots/phase-8/01-settings.png) |
| Settings validation | [02](screenshots/phase-8/02-settings-validation.png) |
| Simulated connection success | [03](screenshots/phase-8/03-connection-success.png) |
| Connection error | [04](screenshots/phase-8/04-connection-error.png) |
| Extraction error | [05](screenshots/phase-8/05-extraction-error.png) |
| Authentication error | [06](screenshots/phase-8/06-authentication-error.png) |
| Small connection error | [07a](screenshots/phase-8/07a-small-connection-error.png) |
| Small Settings, top and scrolled actions | [07b](screenshots/phase-8/07b-small-settings.png), [07c](screenshots/phase-8/07c-small-settings-actions.png) |
| Small extraction / authentication errors | [07d](screenshots/phase-8/07d-small-extraction-error.png), [07e](screenshots/phase-8/07e-small-authentication-error.png) |
| Loading feedback / saved settings | [09](screenshots/phase-8/09-connection-loading.png), [10](screenshots/phase-8/10-settings-saved.png) |
| Retained settings opened from an error | [11](screenshots/phase-8/11-settings-from-error.png) |
| Retry retained the receipt; recovery reaches Summary | [12](screenshots/phase-8/12-retry-preserved-receipt.png), [13](screenshots/phase-8/13-recovery-summary.png) |
| Cancelled Change photo preserves Preview | [14](screenshots/phase-8/14-photo-change-cancelled.png) |
| Simulated connection-test failure / unsaved changes | [15](screenshots/phase-8/15-settings-connection-failure.png), [16](screenshots/phase-8/16-unsaved-settings-dialog.png) |

[Recovery workflow recording](recordings/phase-8-recovery-workflow.mp4), about
19.7 seconds / 7.3 MB, shows the connection-error recovery through Settings,
Review and Summary back to Home. Tokens remain masked in the captures/recording.

## Future backend integration and remaining limits

1. Inject a real `ReceiptProcessingService` into `ReceiptifyApp`. Read a validated
   immutable settings snapshot at the start of each operation, and map transport,
   timeout, authorization and payload errors into the existing failure enum.
   Return typed nullable extraction fields/unreadable metadata for valid partial
   results. Preserve operation cancellation and UI generation/current-route guards.
2. Implement `ConnectionTestService` with the chosen backend's connection/auth
   protocol. The UI and service boundaries already separate testing from saving.
   When actual transport is introduced, update result metadata/copy so live
   checks are clearly distinguished from the current simulated feedback.
3. Keep real endpoint/authentication details, response parsing and any future
   image encoding in service adapters. The real adapters must not inherit the
   mock timers or determine outcomes from hardcoded credential values.
4. When persistent credentials are authorized in a later phase, introduce an
   appropriate platform-secure store separately. This phase uses memory only;
   it does not claim durable or encrypted credential storage. Continue masking
   tokens and redacting diagnostics; do not place them in URLs, feedback or logs.
5. Replace the temporary mascot aliases with dedicated worried/confused/locked
   artwork without altering the existing assets or error layout.

No actual API, AI, OCR, Base64, database, permanent credential storage, history,
export or sharing was added. Mock extraction remains independent of selected
image content and saved settings. Settings disappear when the app session ends.
iOS-compatible Flutter code and the existing iOS project were preserved; native
iOS compilation/device testing remains unverified on this Windows machine.
The existing non-failing Gradle native-access/Flutter engine-flag notices remain.

## Changed files

Created:

- `lib/core/service_settings_scope.dart`
- `lib/core/validation/service_settings_validation.dart`
- `lib/models/service_settings.dart`
- `lib/models/receipt_processing_failure.dart`
- `lib/services/connection_test_service.dart`
- `lib/screens/settings/settings_screen.dart`
- `lib/screens/errors/processing_error_screen.dart`
- `lib/widgets/screen_entrance.dart`
- `tool/error_scenarios.dart`
- `test/service_settings_test.dart`
- `test/settings_screen_test.dart`
- `test/processing_errors_test.dart`
- `test/support/controlled_connection_service.dart`
- `test/support/phase8_harness.dart`
- This report, Phase 8 test/build logs, captures in `docs/screenshots/phase-8/`,
  and `docs/recordings/phase-8-recovery-workflow.mp4`.

Modified:

- `lib/app.dart` — own and share the current settings session and injectable connection tester.
- `lib/services/receipt_processing_service.dart` — typed/injectable simulated failures.
- `lib/screens/processing/processing_screen.dart` — report failures safely; existing visual layout retained.
- `lib/screens/preview/preview_screen.dart` — error navigation, retry and change-photo orchestration.
- `lib/screens/home/home_screen.dart` — connect the existing gear with a duplicate-route guard.
- `lib/core/constants/app_assets.dart` — replaceable error mascot aliases.
- `lib/widgets/receiptify_icon.dart` — eye, link, connection, question and lock outlines.
- `lib/widgets/mascot_illustration.dart` — optional asset/key with existing defaults unchanged.
- `lib/widgets/neo_button.dart` — optional primary label style, default unchanged.
- `lib/widgets/neo_icon_button.dart` — support disabled callbacks.
- `lib/widgets/receipt_form_field.dart` — optional secret-input behaviour, normal defaults unchanged.
- `lib/widgets/discard_changes_dialog.dart` — optional settings-specific message, receipt default unchanged.
- `test/home_screen_test.dart`, `test/processing_screen_test.dart` — replace placeholder/failure-toast expectations with functional routes.
- `test/support/controlled_processing_service.dart` — controllable typed failure/malformed outcomes.
- `README.md` — Settings, error recovery and scenario instructions.

No dependencies were added or upgraded. `pubspec.yaml`, mascot files, launcher
icon and platform permissions were unchanged. The user-provided reference file
was only read. No unrelated projects, global Flutter configuration or GitHub
resources were modified. Work stops after Phase 8 for visual review.
