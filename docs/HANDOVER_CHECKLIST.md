# Receiptify frontend handover checklist

ITT632 Mobile Computing — Receipt Field Extractor, Phase 10.

## Completed frontend

- [x] Approved neo-brutalist design system, local fonts and reusable controls.
- [x] Startup-only Splash and Home; Android/iOS native lime launch background.
- [x] Supplied custom Android legacy/adaptive/round and iOS launcher resources.
- [x] Real camera/gallery selection, source-aware replacement and cancellation.
- [x] Original-image Preview and enlarged pinch/pan/double-tap viewer.
- [x] Processing animation, Cancel/Back, retry and stale-result protection.
- [x] Editable Review, missing/invalid warnings and unsaved-change dialogs.
- [x] Summary, Back/edit/reconfirm and clean consecutive scans.
- [x] Session Settings, validation, masked/revealable dummy token and feedback.
- [x] Connection/timeout/authentication/extraction error recovery.
- [x] Dedicated mascots, short-screen layouts, 200% text and reduced-motion tests.
- [x] Backend integration guide, README, preserved phase reports/tests/scenarios.

## Explicitly simulated

- [x] Extraction returns deterministic fictional fixtures after a mock-only
  three-second delay. No image content is read for analysis.
- [x] Connection checks return injected outcomes after a mock-only 900 ms delay.
- [x] Errors can be injected through separate developer entry points.
- [x] Mock data/Simulated error indicators remain visible.
- [x] Settings is optional for mock extraction and lasts only for the app session.

## Handover artifacts and acceptance

- `Receiptify_Frontend.zip`: source, platform files, pubspec.lock, bundled fonts,
  canonical mascots, tests, fictional fixtures, scenario tools and documentation.
- `Receiptify_Demo.apk`: normal lib/main.dart Android debug demonstration.
- `BACKEND_INTEGRATION_GUIDE.md`, `README.md`, this checklist.
- `Screenshots/`: final direct Flutter_API35 captures and screen index.
- `Receiptify_Demo.mp4`: complete coherent fictional gallery workflow.
- `Verification/`: final QA report, command logs and artifact hashes/sizes.

The final [Phase 10 report](phase-10.md) distinguishes automated/device checks,
records exact file sizes/locations and documents independent ZIP verification.
The external artifact manifest avoids treating a debug APK as a signed release.
On Windows a developer needs normal Flutter plugin-link privileges or the
documented optional project-local junction helper in tool/.

Verified byte-identical misspelled moscot_confused.png/moscot_offline.png are
omitted only from the ZIP. Both originals remain in the working project.
Their canonical counterparts and all application/test/scenario source remain.
Working-project assets/documentation and older recordings are preserved.
Build caches, IDE/SDK paths, secrets and old raw recordings are not packaged;
the final demo remains included. Nothing was committed, pushed or uploaded.

## Remaining backend and production responsibilities

- [ ] Agree API endpoints, authentication, request/JSON schemas, partial-field
  semantics, decimal precision, timeouts and safe errors with the backend owner.
- [ ] Deploy/configure Ollama, Open WebUI and backend infrastructure.
- [ ] Implement real OCR/AI and injectable processing/connection adapters.
- [ ] Add image encoding only if the agreed transport requires it.
- [ ] Add sanitized response parsing, network cancellation and live adapter tests.
- [ ] Revise simulated Settings copy and mark genuine live outcomes isMock:false.
- [ ] Decide HTTPS/trust, Android release networking and credential lifecycle.
- [ ] Introduce platform-secure persistent credentials only when separately scoped.
- [ ] Verify iOS on macOS/Xcode, physical camera quality, permissions, TalkBack,
  actual OS low-memory picker recovery and production performance.
- [ ] Resolve Small_Phone availability/authorization for that specific AVD.
- [ ] Choose production application identity, release signing and distribution.

Database, receipt history and authentication accounts are not implemented and
were outside the frontend assignment. See the integration guide before changing
UI/service contracts. Frontend work stops after Phase 10.
