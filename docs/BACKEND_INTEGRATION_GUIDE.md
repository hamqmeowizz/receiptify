# Receiptify backend integration guide

ITT632 Mobile Computing — Receipt Field Extractor. Phase 10, 12 December 2026.
The frontend uses **mock extraction and simulated connection checks**. Images
are not analysed. No OCR, HTTP, Base64 or backend JSON integration exists.

## Architecture and folder structure

Constructor injection, Flutter state and a small settings scope separate the UI
from services. No networking or state-management package is installed.

```text
lib/main.dart                         Normal service composition entry point
lib/app.dart                          ReceiptifyApp, startup and shared settings
lib/core/constants/                   AppAssets, AppSpacing, NeoTokens, MotionTokens
lib/core/theme/                       AppColors, AppTypography, AppTheme, receiptRoute
lib/core/validation/                  ReceiptValidation, ServiceSettingsValidation
lib/core/service_settings_scope.dart  ServiceSettingsScope above Navigator
lib/models/                           Image, receipt, settings and failure types
lib/services/                         Picker/processing/check contracts; isolated mocks
lib/screens/                          Splash, Home, Preview/viewer, Processing, Review,
                                      Summary, Settings and errors
lib/widgets/                          Shared controls, forms, dialogs and illustrations
test/fixtures/                        Fictional images; not bundled production assets
tool/                                 Separate scenario targets and asset generators
assets/                               Supplied images, local fonts and OFL licences
android/, ios/                        Mobile platform configuration
docs/                                 Phase history, QA and integration guidance
```

## Workflow and session ownership

Splash → root Home → native Camera/Gallery → Preview → Processing → Review
Details → Summary → same Home. Processing replaces its route with Review;
Summary pushes above Review. Back from Summary retains edits and image.
Scan another receipt clears confirmation and all receipt routes. Splash appears
only at startup. Settings is optional for the mock workflow.

`PreviewScreen` owns the selected image and `ReceiptReviewSession`.
`ProcessingScreen` creates that session after success and sends it to
`ReviewDetailsScreen`. Review validates corrections, stores `ConfirmedReceipt`
and opens `SummaryScreen`. There is no database, receipt history or global draft.

## Image selection and available bytes

`ReceiptImageService.pick(ReceiptImageSource)` returns `Future<ReceiptImage?>`;
null means cancellation. `ImagePickerReceiptService` in
`lib/services/receipt_image_service.dart` uses image_picker, preserves original
quality/dimensions, avoids full metadata and validates a small decoded frame
without rewriting the source. `recoverLostImage()` runs when Home first mounts.
Its Android cache marker contains only the pending source name.

`ReceiptImage` in `lib/models/receipt_image.dart` contains:

| Member | Type and meaning |
| --- | --- |
| `file` | `XFile`, picker-owned session file |
| `source` | `ReceiptImageSource.camera` or `.gallery` |
| `pixelWidth`, `pixelHeight` | `int`, validated source dimensions |
| `localPath` | Local `String` path, not an API URL |
| `readBytes()` | `Future<Uint8List>` of original selected image bytes |

Read bytes inside the future processing adapter, never a screen. If the agreed
request protocol needs Base64, put encoding in that service or a private helper.
Do not add encoding before agreeing the contract; multipart may be preferable.
Handle large-image memory overhead, accepted formats, size limits and expired
picker cache safely. Never upload paths, log image bytes or delete gallery
originals. No durable image storage is currently provided.

## Models and field validation

`lib/models/receipt_data.dart` defines the existing types:

| Model | Fields |
| --- | --- |
| `ExtractedReceipt` | nullable String merchant/date/currency/receiptNumber; nullable double total; immutable `Set<ReceiptField> unreadableFields` |
| `ConfirmedReceipt` | non-null String merchant/currency/total/receiptNumber; DateTime date |
| `ReceiptReviewSession` | original image, extraction, bool isMock, nullable confirmed; `clear()` clears confirmation |

`ReceiptField` enumerates merchant, date, currency, total and receiptNumber.
Dates arrive as ISO YYYY-MM-DD strings. Identifiers remain strings, retaining
leading zeros, slashes, hyphens and spaces. Do not invent missing currency,
dates or zero totals. Null/unreadable metadata keeps a field empty for correction.
Even an otherwise valid extraction with every field missing belongs in Review.

`ReceiptValidation.initialValues()`, `error()`, `normalize()`, `parseDate()` and
`formatTotal()` implement strict calendar dates (years 1–9999), nonempty fields,
three alphabetic currency letters and nonnegative amounts with up to two decimal
places. Currency validation checks format, not a currency catalogue. Confirmed
totals are exact two-place decimal strings; extracted totals currently use
double. Agree money precision with the backend, reject non-finite numbers and
avoid silent rounding. Any future decimal-model change needs regression tests.

Review shows amber missing fields, red invalid values, an updating warning count
and first-invalid-field focus. It protects actual unsaved edits. Source extraction
remains unchanged. Summary reads confirmed values rather than mock/source values.

## Exact processing and connection integration points

| File / class / method | Future integration work |
| --- | --- |
| `lib/main.dart`, `ReceiptifyApp` in `lib/app.dart` | Compose and inject live service adapters and a shared settings store |
| `lib/services/receipt_processing_service.dart`, `ReceiptProcessingService.start(ReceiptImage)` | Implement this interface in a new live adapter |
| `ReceiptProcessingOperation.result` and `cancel()` | One asynchronous typed result, idempotent cancellation, resource release |
| New service-private request/response helpers | Read bytes, optional encoding, HTTP request, deadline and JSON parsing |
| `lib/services/connection_test_service.dart`, `ConnectionTestService.start(ServiceSettings)` | Implement the backend's agreed connectivity/authentication check |
| `lib/screens/settings/settings_screen.dart`, `_test()` and simulation copy | Replace simulated feedback/placeholder wording when introducing live checks |

`MockReceiptProcessingService` owns its three-second Timer and defaults to
`MockReceiptFixtures.missingReceiptNumber`. `MockConnectionTestService` owns its
900 ms Timer. **Implement the interfaces directly; do not inherit mock services
or their delays.** Keep `SequenceMockReceiptService` and tool targets for QA.

Illustrative composition outline (not executable backend code): create one
`ServiceSettingsStore`, give it to `ReceiptifyApp(settingsStore: …)` and the new
processing adapter, and pass the adapters through `processingService` and
`connectionTestService`. Snapshot `store.value` at each operation so a retry sees
newly saved settings. Services must not depend on BuildContext. The root app
clears its session store on disposal.

No endpoint, method, authorization scheme, JSON format or Ollama/Open WebUI
deployment is specified here. Obtain those from the backend owner. Do not put
infrastructure administrator credentials in the mobile client.

## Response parsing and error mapping

Validate the agreed response in a service parser, then return
`ReceiptProcessingOutcome.completed(extractedReceipt, isMock: false)`.
`ProcessingScreen._finish()` in `lib/screens/processing/processing_screen.dart`
already forwards those typed values through the session to Review. Screens do
not need JSON parsing. Partial results retain nullable fields/unreadable metadata.

Return `ReceiptProcessingOutcome.failed(failure: …)` for whole-operation errors.
`ReceiptProcessingFailure` lives in `lib/models/receipt_processing_failure.dart`:

| Failure | Existing screen and actions |
| --- | --- |
| connection | Can't reach server; Retry / Open settings |
| timeout | Same heading, timeout-specific explanation |
| authentication | Access denied; Open settings / Retry; separate lock cue |
| invalidResponse | Couldn't read receipt; Try again / Change photo |

Map transport failures, deadlines, denied access and unusable/malformed payloads
to these categories. Agree specific status-code semantics with the backend first.
Missing fields are not whole-response errors. Unexpected exceptions and completed
outcomes without a receipt safely fall back to invalidResponse. Do not expose raw
server errors, request bodies or credentials in UI feedback.

`ConnectionTestResult` supports success, connectionFailure, timeout,
authenticationFailure and cancelled. Settings currently hardcodes simulated
copy. Revise that copy with the live adapter; merely injecting real transport
would leave misleading simulated feedback. Testing uses a draft and does not
save it implicitly; saving does not test implicitly.

## Settings and credential security

`ServiceSettings` holds immutable serviceUrl/apiToken strings.
`ServiceSettingsStore.value` is memory-only and shared via `ServiceSettingsScope`.
URL validation accepts HTTP(S) hosts/ports/base paths and rejects whitespace,
embedded credentials, query and fragment. Tokens must be nonempty. Production
HTTPS/local-development exceptions and trust policy need separate agreement.
Review Android release network permission/cleartext policy then; the debug
INTERNET permission is not a production networking configuration.

The token is masked with explicit reveal, keyboard suggestions/learning disabled,
and model diagnostics redacted. Memory retention is not secure persistent storage.
No secure-store package exists. Use dummy values for frontend QA. Never hardcode
secrets or include them in URLs, logs, feedback, screenshots, source, ZIP or crash
reports. Define least privilege, image retention/consent and backend access control.

## Cancellation, retries and stale responses

Cancel/Android Back synchronously stops Processing animation and calls cancel().
Mounted/settled/current-route guards reject late responses even if transport
cannot abort. The future adapter must settle once, abort where supported and
release resources. Check cancellation between awaited byte-read/request/parse
steps. Do not remove UI guards when adding HTTP cancellation.

Settings uses a generation counter to reject obsolete checks after editing,
leaving or disposal. Errors open once above retained Preview. Retry closes the
error and uses the exact original image. Settings round trips preserve it.
Cancelled image replacement retains Preview's image. Existing synchronous
button/route guards prevent duplicate requests and stacked screens. Retry is
user initiated; avoid hidden retries that duplicate backend work.

## Switching to live mode and testing real extraction

1. Agree request/response, partial fields, decimal precision, timeouts, safe
   errors and authentication with the backend owner.
2. Implement/inject both live adapters in normal lib/main.dart. Keep tool mock
   targets separate. Mark only genuine live data isMock:false, revise Settings
   copy, and never hide mock labels or silently fall back to fabricated success.
3. Add sanitized parser/transport tests for successful and partial payloads,
   malformed data, denial, offline, timeout, cancellation and stale completions.
4. Run `dart format lib test tool`, `flutter analyze`, `flutter test` and
   `flutter build apk --debug`. Preserve all existing frontend regressions.
5. Use an authorized test backend and fictional photos. Verify different actual
   receipts produce different real results. Exercise camera/gallery, edits,
   settings changes, Back, cancel/immediate retry, multiple scans and source
   retention. Check sanitized logs for leaks. Recheck 360×640, 200% text and
   reduced motion; distinguish automated from device evidence.
6. Build/test iOS with macOS/Xcode: permissions, HEIC, transport security,
   launcher icon and physical-device performance are not verified on Windows.

## Remaining development responsibilities

Backend infrastructure, Ollama/Open WebUI, actual OCR/AI, API/JSON contract,
transport/cancellation, optional encoding, production connection testing,
network policy and credential lifecycle remain backend integration work.
Database/history/accounts were not requested. Production application identifiers,
release signing and store deployment remain unset: the demo uses
com.example.receiptify and debug signing. See [final QA](phase-10.md) and
[handover checklist](HANDOVER_CHECKLIST.md).
