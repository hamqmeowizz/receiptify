# Phase 7 — Receipt Summary and complete workflow

Completed on 12 December 2026 in `C:\FlutterProjects\receiptify`.

## Implemented behaviour

The complete workflow is Home → Camera/Gallery → Preview → Processing → Review
Details → Summary → the existing Home. Valid confirmation stores the corrected
`ConfirmedReceipt` in the existing review session and opens Summary. Invalid
confirmation stays on Review. The old confirmation SnackBar is removed.
No duplicate receipt model was introduced.

Summary preserves the approved ivory/lime palette, bundled fonts, outlined
buttons and hard shadows. It contains:

- The existing outlined Back control and bold italic Summary heading.
- The supplied transparent `mascot_success.png`, unchanged, using BoxFit.contain.
- A single subtle scale/bounce entrance and a short card fade/slide, using one
  disposable Flutter animation controller over 600 ms. Reduced motion displays
  the finished composition immediately; there is no continuous Summary animation.
- A soft-yellow Details confirmed banner with a new outlined check-circle icon.
- A reusable receipt card drawn with Flutter Path/Canvas: white paper, rounded
  upper corners, black border, hard offset shadow, torn bottom and dashed rules.
- Highlighted currency and exact two-place amount, centred merchant, ISO date
  and receipt number, all taken from the corrected object. Long strings and
  very large amounts wrap; no ellipsis or max-line truncation is used.
- A discreet Mock data indicator when the current processing result is mock.
- A full-width Scan another receipt action that remains visible while the
  Summary content scrolls. SafeArea and large-text/narrow-screen field layout
  preserve access to all receipt information.

Summary is pushed above the existing Review. Header Back and Android Back restore
the same Review state and image without running processing. Further corrections
and reconfirmation produce an updated Summary. A synchronous guard prevents
rapid taps from adding duplicate Summary routes. Existing Review unsaved-change
protection remains active after returning and making further changes.

Scan another receipt clears the session confirmation and pops every receipt
route back to the existing root/Home. Home is not recreated, and Splash does not
replay during this action. Preview disposal clears its review reference and
evicts only its selected receipt's decoded image cache entry. Route disposal
releases form controllers, focus nodes and animation controllers. The application
does not delete any supplied or gallery file; native picker temporary files
remain managed by the operating system cache.

## Matching fictional receipt documents

Added [receipt_assignment.png](../test/fixtures/receipt_assignment.png), 900×1350:

- Campus Print Shop.
- 20 NOV 2026.
- Printing RM5.40; Binding RM2.00; total RM7.40.
- Intentionally smudged receipt number; no real identifier is concealed beneath it.
- Explicit fictional/demo-only marking, with no purchase or personal data.

The emulator workflow uses this document and `CPS-1024` as the manual correction.
The primary processing, Review, image-service and workflow tests use it too.
[receipt_assignment_total_cropped.png](../test/fixtures/receipt_assignment_total_cropped.png),
900×760, shows the same document with the total outside the capture for future
missing-total testing. Both files have decode/contain/viewer regression coverage.
Legacy image-format fixtures and earlier-phase screenshots were retained.

The deterministic development generator uses Flutter Canvas/TextPainter and the
existing bundled font, with no extra imaging dependency:

```powershell
flutter test tool/generate_demo_receipts.dart
```

The PNGs and generator are outside production assets. The built APK contains the
success mascot and does **not** bundle the fictional test receipts. Mock Scenario
A remains the normal default and returns its fixture independently of photo
content. For a cropped-image test, Scenario B can be injected using the existing
development entry point; no content recognition or automatic scenario selection
is implied. See [fixture notes](../test/fixtures/README.md).

## Verification results

| Check | Result |
| --- | --- |
| `dart format lib test tool` | Passed; final check changed zero files |
| `flutter analyze` | Passed, no issues |
| `flutter test` | **153 passed**: all 133 earlier tests retained/updated, 18 Summary tests and two additional image-format cases |
| Explicit fixture generator run | Passed separately, one generator test |
| `flutter build apk --debug` | Passed |
| Normal debug install/launch | Passed with `flutter run -d emulator-5554 --debug --no-resident` |
| Flutter_API35 | Verified AVD name; Android 15/API 35, emulator-5554 |
| Standard receipt workflow | Gallery → Preview → Processing → missing number correction → Summary → Home verified |
| Back/edit/reconfirm | Header Back retained values; updated merchant, USD 12.50 and 0001/CPS-1024 displayed correctly |
| Android Back from Summary | Returned to Review with CPS-1024 and the original image preserved; reconfirmation reopened Summary |
| Long values | Long merchant and receipt identifier wrapped without overflow; full card reachable by scrolling |
| Fresh scans | After the edited receipt, another scan returned to MYR 7.40 and an empty/missing number, without previous edits |
| Small viewport | 360×640 logical pixels tested on the same AVD; all receipt values reachable and action visible |
| Medium viewport | 393×852 logical pixels; standard Summary fits without scrolling |
| Runtime error check | No Flutter error entries returned by the emulator log check |
| Original gallery document | Device SHA-256 remained identical to the source fixture after repeated scans |

The emulator's temporary 786×1704 screenshot size was reset to its physical
720×1280 display at DPR 2. The installed application uses the normal `lib/main.dart`
entry point and mock Scenario A. No global Flutter configuration was changed.

Automated Summary tests cover successful/invalid confirmation; all five fields;
corrected values overriding the source mock; two-place formatting, zero and very
large totals; long names and unbroken identifiers; leading zeros and punctuation;
both Back mechanisms and reconfirmation; duplicate taps; session/route clearing;
Back from the cleared root; repeated scans and stale callbacks; source-file
preservation; reduced motion, preference changes and ticker disposal. Layout
cases include 320×568, 360×640, 393×852, 640×360 and 800×1024, with 200% text in
the larger-text cases. Previous camera/gallery, zoom, validation, cancellation,
lost-data recovery and animation regressions continue to pass.

[Complete test output](phase-7-test-results.txt) ·
[Focused Summary test output](phase-7-summary-test-results.txt).

## Screenshots and recording

All captures are direct emulator screenshots of actual widgets. Regular captures
are 786×1704 physical pixels; small captures are 720×1280.

| Requested state | Capture |
| --- | --- |
| Standard Summary, manual correction CPS-1024 | [01](screenshots/phase-7/01-standard-summary.png) |
| Summary with corrected name, USD 12.50 and leading-zero receipt number | [02](screenshots/phase-7/02-corrected-summary.png) |
| Long merchant/receipt number, full values after scrolling | [03](screenshots/phase-7/03-long-values-summary.png), [top](screenshots/phase-7/03b-long-values-top.png) |
| Small Summary with all fields/action, and top of the scroll view | [04](screenshots/phase-7/04-small-summary.png), [top](screenshots/phase-7/04b-small-summary-top.png) |
| Existing Home after Scan another receipt | [05](screenshots/phase-7/05-home-after-new-scan.png) |
| Matching fictional receipt in Preview | [06](screenshots/phase-7/06-matching-receipt-preview.png) |
| Fresh Review without edits from the previous receipt | [07](screenshots/phase-7/07-fresh-review.png) |
| Review restored by Android Back from Summary | [08](screenshots/phase-7/08-system-back-review.png) |

[Complete workflow recording](recordings/phase-7-workflow.mp4): approximately
19.9 seconds, 7.1 MB, showing Home → native gallery → Preview → Processing →
Review correction → Summary → Home. No Splash is replayed by Scan another receipt.

## Visual differences and remaining limitations

The Summary uses a clean white receipt surface rather than a photographic paper
texture. Its serrated edge and hard shadow are drawn widgets. The supplied
success illustration is used unchanged, and the existing bundled italic branding
remains. Platform status/navigation bars, the Mock data label and responsive
spacing differ slightly from the reference. Short screens scroll; the primary
action can wrap to two lines, and long data expands the card instead of being
truncated. The screenshot pair for each long/small case shows the top and the
complete receipt information after scrolling.

Processing is still a three-second mock, with no AI, API, upload, Base64 or
production parsing. It does not inspect an arbitrary selected image. Data lives
only in the active in-memory session and is cleared by Scan another receipt or
leaving its Preview session. There is no database, history, export, sharing or
Settings implementation. The iOS project and mobile-compatible Flutter widgets
are preserved; iOS compilation/device testing requires macOS/Xcode and was not
performed here. The Android build still emits existing non-failing Gradle native
access and Flutter engine-flag notices.

## File manifest

Created:

- `lib/screens/summary/summary_screen.dart` — Summary layout, finite entrance and return-to-Home action.
- `lib/widgets/receipt_summary_card.dart` — responsive corrected values and drawn receipt paper/separators.
- `test/summary_workflow_test.dart` — 18 Summary/workflow/accessibility/lifecycle tests.
- `tool/generate_demo_receipts.dart` — explicit development-only document generator.
- `test/fixtures/receipt_assignment.png`, `receipt_assignment_total_cropped.png` and `README.md`.
- This report, the two Phase 7 test-output files, captures under `docs/screenshots/phase-7/`,
  and `docs/recordings/phase-7-workflow.mp4`.

Modified:

- `lib/core/constants/app_assets.dart` — success asset token.
- `lib/core/constants/design_tokens.dart` — Summary entrance duration.
- `lib/models/receipt_data.dart` — clear the existing session confirmation; no duplicate model.
- `lib/screens/review/review_details_screen.dart` — guarded Summary navigation after valid confirmation.
- `lib/screens/preview/preview_screen.dart` — session/image-cache release on disposal.
- `lib/widgets/receiptify_icon.dart` — outlined check-circle icon.
- `pubspec.yaml` — register the user-provided `assets/images/mascot_success.png`.
- `test/review_details_screen_test.dart` — Summary-aware confirmation coverage and matching fixture.
- `test/processing_screen_test.dart`, `test/receipt_image_service_test.dart` — matching primary fixture.
- `test/receipt_flow_test.dart` — matching primary fixture and two additional image-shape cases.
- `README.md` — completed workflow, lifecycle, Summary and test-document instructions.

The supplied success PNG was used unchanged. **No dependencies were added or
upgraded.** Existing Home/Splash designs, launcher icon, platform permissions and
backend boundaries were preserved. No unrelated projects or GitHub resources
were modified. Work stops after Phase 7 for visual review.
