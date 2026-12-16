# Phase 6 — Editable receipt review and field validation

Completed on 12 December 2026 in `C:\FlutterProjects\receiptify`.

## Result

The workflow is now Home → Camera/Gallery → Preview → Processing → Review
Details. Successful processing replaces its route; Back returns to the original
Preview without another processing animation. The old simulation-complete
SnackBar is removed. Cancellation, failure recovery, repeated-tap guards and
stale-response protection remain in place.

Review uses the approved ivory/lime palette, bundled Archivo Black and DM Sans,
outlined controls and hard shadows. It displays the actual selected image,
reuses the full-screen zoom viewer, and shows a discreet `Mock data` label.
No dependencies, platform permissions, launcher resources or assets changed.
Home and Splash were preserved.

## Data and validation

- `ExtractedReceipt` contains nullable source values and an immutable copy of
  unreadable-field metadata. `ReceiptProcessingOutcome` carries status, data and
  the mock flag through the injectable processing contract. The three-second
  delay remains exclusively in the mock service.
- Fixtures A–E live outside the widgets. A is the normal default: Campus Print
  Shop, 2026-11-20, MYR, 7.40, missing receipt number. B omits total; C is complete;
  D omits date and receipt number; E has all fields unreadable.
- Missing/unreadable fields remain empty, with amber styling, readable helper
  text and a warning indicator. Invalid manual input uses red styling and a
  specific message. Valid fields use black outlines. Counts update as values
  change and the banner disappears at zero.
- Merchant names and receipt numbers trim surrounding whitespace and otherwise
  retain punctuation, spaces, slashes, hyphens and leading zeros.
- Dates require a real calendar date in YYYY-MM-DD format. Leap years and
  century rules are checked; invalid dates are not silently normalized. The
  picker spans years 1–9999, the supported four-digit date range, with no
  past/future business-date restriction. Its action text is black for contrast.
- Currency uses the permitted editable three-letter field. It normalizes to
  uppercase and validates alphabetic format. It does not assume MYR when missing
  or consult an ISO currency catalogue.
- Totals accept zero or positive decimal values with at most two decimal places.
  Negative, malformed, non-finite and overprecision values remain available for
  correction. Valid values become exact two-place decimal strings on blur or
  confirmation; no floating-point rounding or truncation is used for edits.
- Confirmation requires all five values, scrolls/focuses the first invalid field,
  or dismisses the keyboard and stores a typed `ConfirmedReceipt` in the shared
  in-memory review session owned by Preview. It shows `Receipt details confirmed.`
  and stays on Review. The source image object, bytes and extraction are retained.
- Actual unsaved changes trigger the branded Keep editing / Discard changes
  dialog for header Back and Android Back. Equivalent formatting and restored
  original values do not count as changes. Confirmation updates the saved
  baseline. The viewer preserves edits and never triggers the discard dialog.
- SafeArea, scrolling, keyboard Next/Done, first-error focus, narrow/large-text
  field stacking and controller/focus-node disposal are implemented. Drafts
  survive ordinary rebuilds and rotation within the active review session.

## Verification

| Check | Result |
| --- | --- |
| `dart format lib test tool` | Passed |
| `flutter analyze` | Passed, no issues |
| `flutter test` | **133 passed**; 100 earlier regression tests retained and updated for route replacement |
| `flutter build apk --debug` | Passed |
| Final normal-entry-point debug build/install/launch | Passed with `flutter run -d emulator-5554 --debug --no-resident` |
| Flutter_API35 | Android 15 / API 35, emulator-5554 |
| Gallery → Preview → Processing → Review → confirmation | Verified with the existing fictional portrait receipt |
| Review → image viewer → Review | Verified; corrected receipt number retained |
| Android Back after confirmation | Returned to Preview with the same receipt |
| Unsaved changes | Branded dialog observed; Keep editing retained changes |
| Processing cancellation and retry | Returned silently to Preview, stayed there beyond the old completion time, then retry opened Review |
| Small viewport | 360×640 logical pixels; scrolling exposes all fields and Confirm details |
| Medium viewport | 393×852 logical pixels; complete default Review fits |
| Runtime errors | No Flutter error entries in the emulator log check |

Automated coverage includes all five fixtures at the service and screen levels;
editing every field; warning counts and missing-field correction/re-clearing;
strict dates; currency formats; negative, malformed, non-finite, zero and exact
decimal totals; whitespace-only input; receipt strings with leading zeros;
confirmation and saved baseline; header/system Back; viewer preservation;
keyboard Next/Done; rotation; disposal; route replacement; repeated taps;
cancellation, immediate retry and late completion protection. Existing tests
also retain reduced-motion, scanning animation and image-source coverage.

Review layout tests use 200% text and keyboard insets at 320×568, 360×640,
393×852, 800×1024 and 640×360 logical pixels. No overflows or leaked tickers were
reported. [Full test output](phase-6-test-results.txt).

The medium emulator size was temporary; `adb shell wm size reset` restored the
physical 720×1280 display (360×640 logical pixels at DPR 2). The final installed
app uses `lib/main.dart` and Scenario A. B/D captures used the separate
development entry point, without a scenario selector in the product UI:

```powershell
flutter run -d emulator-5554 -t tool/review_scenarios.dart --dart-define=RECEIPTIFY_MOCK_SCENARIO=B
```

## Screenshots and recording

These are uncomposited emulator screenshots of real Flutter widgets. The normal
captures are 786×1704 physical pixels; small captures are 720×1280.

| Requested state | Capture |
| --- | --- |
| Default Review, missing receipt number | [01](screenshots/phase-6/01-default-review.png) |
| Corrected receipt number, warning removed | [02](screenshots/phase-6/02-corrected-number.png) |
| Missing total, injected Scenario B | [03](screenshots/phase-6/03-missing-total.png) |
| Missing date and receipt number, injected Scenario D | [04](screenshots/phase-6/04-multiple-missing.png) |
| Complete corrected receipt without warnings, confirmation visible | [05](screenshots/phase-6/05-complete-confirmed.png) |
| Invalid currency and negative total | [06](screenshots/phase-6/06-validation-errors.png) |
| Branded date picker | [07](screenshots/phase-6/07-date-picker.png) |
| Small viewport, top and scrolled actions | [08](screenshots/phase-6/08-small-screen.png), [08b](screenshots/phase-6/08b-small-screen-actions.png) |
| Unsaved-change dialog | [09](screenshots/phase-6/09-discard-dialog.png) |
| Viewer and preserved corrected values on return | [10](screenshots/phase-6/10-receipt-viewer.png), [11](screenshots/phase-6/11-viewer-return.png) |
| Back to Preview; cancelled processing stays on Preview | [12](screenshots/phase-6/12-returned-preview.png), [13](screenshots/phase-6/13-cancelled-preview.png) |

[Home → gallery → Preview → Processing → correction → confirmation recording](recordings/phase-6-workflow.mp4)
was captured with Android screenrecord (18-second limit, approximately 2.5 MB).
The complete fixture C is additionally covered in automated tests; capture 05
shows Scenario A after its missing value was corrected and confirmed.

## Visual differences and limitations

The actual fictional receipt replaces the reference photograph in the thumbnail;
its printed date/number differ from the independent assignment mock results.
The Mock data label makes that simulation explicit. Currency is an editable
code field rather than the reference dropdown, as permitted. Accessible warning
indicators, validation helpers, platform system bars and responsive spacing add
small differences from the reference. Short devices require scrolling, and large
text stacks Currency and Total. The existing bundled fonts and synthesized italic
branding remain unchanged.

Data is in memory only and is lost when its Preview session or the app is closed.
No AI extraction, API, upload, Base64, production parsing, database, history,
Summary or Settings implementation was added. iOS-compatible Flutter widgets
and the existing iOS project were preserved; iOS compilation/device verification
still requires macOS/Xcode. The Android build emits the existing Gradle native
access and Flutter engine-flag informational warnings, but succeeds.

## File manifest

Created:

- `lib/models/receipt_data.dart`
- `lib/core/validation/receipt_validation.dart`
- `lib/services/mock_receipt_fixtures.dart`
- `lib/screens/review/review_details_screen.dart`
- `lib/widgets/receipt_form_field.dart`
- `lib/widgets/discard_changes_dialog.dart`
- `test/receipt_validation_test.dart`
- `test/review_details_screen_test.dart`
- `tool/review_scenarios.dart`
- This report, `docs/phase-6-test-results.txt`, screenshots under
  `docs/screenshots/phase-6/`, and `docs/recordings/phase-6-workflow.mp4`.

Modified:

- `lib/core/theme/app_colors.dart` — semantic amber/red form colors.
- `lib/services/receipt_processing_service.dart` — typed outcomes and fixtures.
- `lib/screens/processing/processing_screen.dart` — replacement navigation and session handoff.
- `lib/screens/preview/preview_screen.dart` — retain review session, remove old completion message.
- `lib/widgets/neo_button.dart` — optional primary icon and trailing/compact secondary options; existing defaults preserved.
- `lib/widgets/information_banner.dart` — reusable icon and text style options.
- `lib/widgets/receiptify_icon.dart` — calendar and expand outlines.
- `test/receipt_flow_test.dart` — success flow goes through Review and back.
- `test/processing_screen_test.dart` — route replacement, original session/image and cancellation checks.
- `test/receipt_processing_service_test.dart` — structured outcomes and all injected fixtures.
- `test/support/controlled_processing_service.dart` — controllable typed outcomes.
- `README.md` — current workflow, validation, architecture and development fixture instructions.

No dependencies were added. `pubspec.yaml` and `pubspec.lock` were unchanged.
No other projects or GitHub resources were modified. Phase 6 stops here for review.
