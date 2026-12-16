# Fictional receipt fixtures

`receipt_assignment.png` (900×1350) is the primary Phase 7 image used by the
review, processing, image-service and complete workflow tests and emulator demo.
It contains Campus Print Shop, 20 NOV 2026, Printing RM5.40, Binding RM2.00,
total RM7.40 and a deliberately smudged receipt number. There is no hidden
receipt identifier beneath the smudge. `CPS-1024` is the example manual entry.
All content is fictional, with no purchase, payment or personal data.

`receipt_assignment_total_cropped.png` (900×760) shows the same document with
the total outside the captured area. It is available for subsequent tests with
injected mock Scenario B. No OCR or extraction is performed by the generator
or app. The current processing mock does not select a scenario from image content.

Regenerate both deterministic documents from Flutter Canvas/TextPainter:

```powershell
flutter test tool/generate_demo_receipts.dart
```

The generator uses Flutter's existing test SDK and bundled DM Sans, with no new
package or external imaging software. The PNGs and generator are outside
production assets and are not included in the APK's asset bundle.

The older `receipt_demo.png`, landscape and long receipt files remain as legacy
image-format/zoom regression fixtures. Earlier phase screenshots are preserved
as historical evidence and show the previous fictional document.
