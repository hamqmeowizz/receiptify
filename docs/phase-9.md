# Phase 9 — Final mascots and complete mock workflow QA

Completed on 12 December 2026 in `C:\FlutterProjects\receiptify`.
All available previous phase reports (2–8) and the Phase 8 small-screen captures
were reviewed. No Phase 1 report is present in the project.

## Changes and confirmed issues fixed

1. **Dedicated artwork integration.** The supplied files on disk were named
   `moscot_confused.png` and `moscot_offline.png`. Both were inspected before
   implementation. They were preserved, with byte-identical copies added under
   the requested `mascot_confused.png` / `mascot_offline.png` names. Both copies
   are registered and bundled. Decoding tests verify transparency and unchanged
   source bytes. Running, scanning and success assets were retained unchanged.
2. **Temporary mascot/badge combinations removed.** Connection and timeout now
   use offline artwork; extraction and authentication use confused artwork. The
   disconnected/question graphics are already in the illustrations, so their
   extra badges were removed. Authentication alone keeps a separate lock at the
   lower right, away from the illustration's question bubble. Images remain
   centred with BoxFit.contain and their original proportions. The lime panels,
   2.5-pixel black borders, hard shadows and subtle float/entrance remain.
3. **Essential explanation clipped by the short body viewport.** Phase 8's fixed
   action area left part of the extraction explanation below the initial scroll
   viewport on short phones. Below 700 logical pixels of SafeArea height, the
   error illustration scales down, margins/gaps decrease, and headings/body use
   compact 28/16-point base sizes. Message and actions now share one scroll view.
   Actions cannot obscure the text. At 360×640/default text, the final captures
   show the full explanation and actions; at 200% text/landscape, scrolling keeps
   every message and action reachable. Regular phone dimensions, font sizes,
   spacing and fixed action behaviour are preserved.

No additional application behaviour bug was confirmed during connected testing.
Native verification used visible Android controls and observed screens; initial
coordinate/timing problems in the verification driver were corrected separately
and are not classified as application defects.

## Fictional Malaysian mock data

Mock data remains isolated in services and uses the existing `ExtractedReceipt`,
`ReceiptProcessingOutcome` and cancellable processing interfaces. No duplicate
receipt model, transport or image-analysis logic was added.

| Scenario key | Fictional fixture / expected data |
| --- | --- |
| `supermarket` | Pasar Ceria Taman Anggerik (Fictional), 2026-11-21, MYR 86.35, PC-000812/26; all fields complete |
| `restaurant` | Dapur Senja Bandar Melati (Fictional), 2026-11-22, MYR 32.80, DS-0042/26; all fields complete |
| `missing_number` | Existing Campus Print Shop assignment sample, MYR 7.40; number empty and marked unreadable |
| `missing_total` | Assignment sample; total empty and marked unreadable |
| `missing_merchant` | 2026-11-23, MYR 18.90, MY-0007; merchant empty and marked unreadable |
| `missing_date` | Kedai Buku Bintang Reka (Fictional), MYR 24.50, KB-0012/26; date empty and marked unreadable |
| `long` | Long fictional Kuala Lumpur supermarket name and leading-zero/slash/hyphen receipt number, MYR 1284.60 |
| `invalid` | Typed invalid-response failure; no invented extracted fields |

`connection`, `authentication` and `timeout` are supported in the same developer
sequence. Each attempt consumes its named outcome; the last outcome repeats.
Cancellation consumes that attempt. The mock does not inspect the image or
credentials to choose an outcome. The existing Mock data / Simulated error
indicators remain visible.

```powershell
flutter run -d emulator-5554 -t tool/mock_workflows.dart --dart-define=RECEIPTIFY_RECEIPTS=supermarket,restaurant,missing_total,connection,missing_number,authentication,missing_merchant,invalid,invalid,missing_date,long
```

This entry point is for development only. No scenario selector or debug controls
were added to the normal interface. Normal `main.dart` retains the approved
default assignment mock and requires no Settings configuration.

## Complete A–J scenario matrix

“Automated” below means connected Flutter widget/service tests with injected
picker results and controlled processing futures. “Flutter_API35” means actual
native activity/image selection and visible app checks on that emulator during
this phase. They are separate evidence types.

| ID | Expected result | Automated actual result | Flutter_API35 actual result | Status |
| --- | --- | --- | --- | --- |
| A — Successful camera flow | Splash → Home → Camera → Preview → Processing → Review → Summary → existing Home | Full connected camera-source route tested; confirmation/session clearing passed | Native Camera2 shutter/Done returned its captured image to Preview. Supermarket fixture reached Review, MYR 86.35 Summary and Home. Full cold-start workflow recorded. | PASS both |
| B — Gallery | Native/injected selection reaches Preview, Review and Summary | Restaurant fixture confirmed using gallery source | Actual Android Photo Picker selected the fictional receipt; restaurant MYR 32.80 reached Summary | PASS both |
| C — Missing fields | Missing values stay empty/amber; correction removes warnings and enables confirmation | Number, total, merchant and date each tested through correction and Summary; original metadata retained | Missing total corrected to 7.40; number to CPS-1024; merchant to a fictional name; date selected in the picker. Each reached Summary. | PASS both |
| D — Edit/reconfirm | Summary Back restores Review; further edits update one Summary | First edit, confirmation, Back and second edit/reconfirmation passed | Restaurant total/number edited and reconfirmed. Final normal app also corrected CPS-1024, confirmed, returned to Review, changed total to 7.50 and reconfirmed. | PASS both |
| E — Connection | Open Settings/test/return/Retry preserves original receipt | Exact ReceiptImage identity and final successful Review/Summary passed | Connection error opened retained session Settings, simulated test succeeded, return/Retry reached missing-number Review and corrected Summary | PASS both |
| F — Authentication | Dummy credential update and retry preserve receipt | Updated dummy token saved; retry used same image and completed | Access denied opened Settings; dummy token updated/saved; Retry reached missing-merchant Review and corrected Summary | PASS both |
| G — Extraction | Retry works; cancelling replacement preserves image; successful replacement updates current Preview | Retry/error, cancelled replacement, replacement identity and success passed | Unreadable error retried into another unreadable error. Change photo cancellation retained Preview; next selection replaced the image, then missing-date result was corrected and confirmed. | PASS both |
| H — Cancellation | Cancel picker/processing; no unexpected late navigation | Picker cancellation, processing Cancel/Back, immediate retry and late non-abortable failures passed | Native camera capture cancellation and gallery replacement cancellation observed. Processing cancelled before its deadline; waiting beyond the old deadline stayed on Preview. Further picker cancellation retained Preview. | PASS both; API-like late callbacks automated only |
| I — Multiple receipts | No previous corrected data/image appears in the next session | Consecutive supermarket/restaurant/long fixtures used distinct image objects, fresh drafts and cleared confirmations | Camera/supermarket, gallery/restaurant, missing-field and recovery receipts were processed consecutively. Each new Review showed its fixture rather than earlier corrections; source changed from camera capture to gallery and replacement image. Long values reached Summary. | PASS both; exact object/cache assertions automated |
| J — Settings | Validate, mask/unmask, protect edits, retain session values and show simulated feedback | Empty/format validation, visibility, Keep/Discard, retention across scans, success/failure/timeout/auth feedback and cancelled checks passed | Empty validation, explicit show/hide, Keep editing, simulated success and saving observed. Later E/F visits retained/updated dummy settings. | PASS; negative connection-test feedback automated in this phase |

## QA and final verification

| Check | Expected | Actual / status |
| --- | --- | --- |
| `dart format lib test tool` | Consistent formatting | PASS; final run changed zero files |
| `flutter analyze` | No errors/warnings | PASS, no issues |
| `flutter test` | Preserve regressions and connected QA | **228 passed**: 209 earlier tests retained/updated plus 19 Phase 9 tests |
| `flutter build apk --debug` | Normal-entry-point APK | PASS |
| Normal install/launch | Ordinary successful mock, no scenario controls | PASS; restored `lib/main.dart`, then verified correction/reconfirmation and Home |
| Flutter_API35 | Actual working emulator | PASS; confirmed AVD name, Android 15/API 35, emulator-5554 |
| Small_Phone | Attempt actual device-specific verification | **BLOCKED**: boot attempted without snapshots/wipe; emulator-5556 appeared ADB-unauthorized and did not become usable. No APK installation or screen verification is claimed. Final device inventory contained only Flutter_API35. |
| 360×640 errors | Explanation readable; actions reachable | PASS, widget bounds and actual captures for connection, timeout, authentication and extraction |
| Regular phone | Preserve approved layout geometry | PASS, 393×852 actual captures; regular error sizing code retained |
| 200% text | Every screen remains usable | PASS automated coverage across Home, Splash, Preview, Processing, Review, Summary, Settings and errors. Compact error messages/actions scroll together. Not claimed as native accessibility-setting verification. |
| Keyboard / long values | Focused inputs and actions reachable; values retained | PASS automated Review/Settings keyboard-inset and long-input tests; manual emulator used hardware text input |
| Android Back | Return to correct prior screen; cleared receipts cannot reopen | PASS automated route checks and native Summary/Settings/error returns; normal completion returns existing Home |
| Duplicate taps | One request/route | PASS automated existing extraction, confirmation, scan and connection-check guards |
| Reduced motion / disposal | Static alternatives and no leaked tickers | PASS automated existing/new route tests; preference changes tested. No native preference modification claimed. |
| Animation | Gentle, lightweight motion | Entrances/floating observed during emulator checks; existing animations preserved. No frame-time benchmark claimed. |
| Loading / failure | Clear simulation state and safe retry | PASS automated all outcome categories; native processing and Settings checks observed |
| Original gallery file | No alteration/deletion | PASS; device assignment PNG SHA-256 remained identical to its source |
| Runtime log | No Flutter errors | Final emulator `flutter:E` check returned none |
| Cleanup | Restore normal app/display | PASS; normal main APK installed, Home ready, display reset to physical 720×1280 at DPR 2 |

The 19 new tests explicitly exercise connected A–J paths, four default small-screen
explanation bounds, source/canonical PNG byte equality and transparency, and the
named scenario sequence. Previous coverage continues to check invalid dates,
currency/decimal formats, zero/large totals, leading zeros, long fields, image
viewer edits, cancellation races and safe resource disposal. Some native timing
races/OS low-memory cases remain outside emulator verification as documented in
earlier phases.

[Full test log](phase-9-test-results.txt) ·
[Connected workflow tests](phase-9-workflow-tests.txt) ·
[Final normal debug build](phase-9-build-results.txt).

## Updated screenshots and recording

These are direct, uncomposited screenshots of real Flutter widgets on Flutter_API35.
Regular captures are 786×1704 physical pixels; small captures are 720×1280.

| Error | Regular | Small |
| --- | --- | --- |
| Connection / offline artwork | [Regular](screenshots/phase-9/error-connection-regular.png) | [Small](screenshots/phase-9/error-connection-small.png) |
| Timeout / offline artwork | [Regular](screenshots/phase-9/error-timeout-regular.png) | [Small](screenshots/phase-9/error-timeout-small.png) |
| Extraction / confused artwork | [Regular](screenshots/phase-9/error-extraction-regular.png) | [Small](screenshots/phase-9/error-extraction-small.png) |
| Authentication / confused + lock | [Regular](screenshots/phase-9/error-authentication-regular.png) | [Small](screenshots/phase-9/error-authentication-small.png) |

Workflow evidence:

- A: [native camera capture in Preview](screenshots/phase-9/A-camera-preview.png),
  [Review](screenshots/phase-9/A-review.png), [supermarket Summary](screenshots/phase-9/A-summary.png),
  [existing Home](screenshots/phase-9/A-home.png).
- B/D: [gallery Preview](screenshots/phase-9/B-gallery-preview.png),
  [restaurant Summary](screenshots/phase-9/B-restaurant-summary.png),
  [edited Summary](screenshots/phase-9/D-edited-summary.png),
  [first normal-app confirmation](screenshots/phase-9/D-first-confirmation.png),
  [reconfirmed MYR 7.50](screenshots/phase-9/D-reconfirmed-normal-app.png).
- C: [missing total](screenshots/phase-9/C-missing-total.png),
  [corrected total](screenshots/phase-9/C-corrected-total.png),
  [missing number](screenshots/phase-9/C-missing-number.png),
  [missing merchant](screenshots/phase-9/C-missing-merchant.png),
  [missing date](screenshots/phase-9/C-missing-date.png).
- E/F: [retained Settings](screenshots/phase-9/E-settings-retained.png),
  [connection recovery](screenshots/phase-9/E-recovered-summary.png),
  [authentication recovery](screenshots/phase-9/F-recovered-summary.png).
- G/H: [cancelled replacement](screenshots/phase-9/G-replacement-cancelled.png),
  [replacement Preview](screenshots/phase-9/G-replaced-preview.png),
  [recovered Summary](screenshots/phase-9/G-recovered-summary.png),
  [cancelled processing](screenshots/phase-9/H-processing-cancelled.png),
  [cancelled selection](screenshots/phase-9/H-selection-cancelled.png).
- I/J: [long values](screenshots/phase-9/I-long-summary.png),
  [settings validation](screenshots/phase-9/J-settings-validation.png),
  [simulated connection success](screenshots/phase-9/J-connection-success.png).
- [Final normal-app Home](screenshots/phase-9/final-home.png).

[Complete successful workflow recording](recordings/phase-9-success-workflow.mp4):
approximately **44.5 seconds, 6.75 MB**, including cold startup/Splash, Home, actual
native Camera2 shutter/accept, Preview, simulated processing, Review confirmation,
Summary and Home. The camera input is an emulator synthetic scene, not a physical
receipt; the named supermarket result is mock data. Gallery checks used the
existing fictional assignment PNG. No image is actually analysed.

## Changed files

Created:

- `assets/images/mascot_confused.png`, `mascot_offline.png` — unchanged-byte canonical copies of the supplied `moscot_` files.
- `lib/services/mock_receipt_scenarios.dart` — isolated named outcomes and injectable sequence service.
- `tool/mock_workflows.dart` — developer-only scenario sequence entry point.
- `tool/device_phase9.py` — local ADB verification helper, not imported/bundled by the application.
- `test/phase9_workflow_test.dart` — connected A–J, asset and compact readability QA.
- This report, Phase 9 logs, screenshots under `docs/screenshots/phase-9/`, and
  `docs/recordings/phase-9-success-workflow.mp4`.

Modified:

- `lib/core/constants/app_assets.dart` — dedicated error asset paths.
- `pubspec.yaml` — register the two canonical PNG assets; no dependency change.
- `lib/screens/errors/processing_error_screen.dart` — artwork/badge integration and compact layout fix; regular geometry retained.
- `lib/services/mock_receipt_fixtures.dart` — fictional supermarket/restaurant, missing merchant/date and long MYR examples; earlier samples retained.
- `test/support/phase8_harness.dart` — preload new artwork and optional unsettled startup for connected testing.
- `test/processing_errors_test.dart` — final asset expectations and scroll-reachability assertions at 200% text.
- `test/processing_screen_test.dart` — preload dedicated error art for existing exception regressions.
- `README.md` — final mascots, compact layout and connected developer workflow instructions.

## Remaining limitations and boundaries

- Small_Phone is not device-verified; its authorization/availability needs a
  separate resolution. Flutter_API35 at the same logical size is distinct evidence.
- 200% text, reduced motion, non-abortable late responses and keyboard insets
  have automated coverage; no physical-device, TalkBack, actual OS memory
  reclamation or iOS verification is claimed. iOS builds require macOS/Xcode.
- Native camera sharpness is not assessed: the emulator supplies a synthetic
  scene. Mock outputs are deterministic and independent of image content.
- Settings remain in memory; no account authentication or durable credential
  store was implemented. Only dummy credentials were used.
- Existing non-blocking Gradle native-access/engine-flag notices remain; one
  emulator build also reported an SDK XML tooling-version notice. Builds pass;
  Flutter/SDK/global configuration was not upgraded or changed to address it.
- No OCR, real API, Base64 conversion, database, history, export, sharing,
  unrelated feature, launcher-icon change or additional dependency was added.
  User gallery originals and all earlier mascot assets were preserved.

Work stops after Phase 9 for visual review.
