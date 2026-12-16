# Phase 2 review — 12 December 2026

## Implemented

Only the Home screen is implemented. Its header, supplied mascot hero, scan
heading, two action buttons, and yellow information banner follow the leftmost
approved reference. Reusable widgets provide primary/secondary buttons,
pressable icon controls, outlined surfaces, information banners, outline icons,
and the animated mascot. No package dependencies were added.

## Verification

- `dart format lib test`: completed.
- `flutter analyze`: no issues.
- `flutter test`: 15 tests passed.
- Android debug APK built and launched on Flutter_API35, Android 15 / API 35.
- The supplied 1536×1024 RGBA mascot loads and decodes successfully; original
  transparency and aspect ratio are preserved with `BoxFit.contain`.
- Widget layout/interaction checks: 320×568, 360×640, 393×852, 430×932,
  800×1024, and landscape 640×360 logical pixels, with no overflow exceptions.
- Accessibility checks: 200% text on 320×568, labelled button actions,
  minimum 48 logical pixel targets, reduced motion at startup and when changed
  while running, and button press/cancellation behavior.
- Emulator visual checks: native 360×640 and temporary 393×852 logical display.
  The original emulator display size was restored after capture.

The 15 tests comprise screen copy/asset decoding, three placeholder actions,
six viewport scenarios, large text, button semantics/touch targets, reduced
motion, live motion preference changes, and press cancellation.

## Screenshots

- [Medium Android screen — 393×852](screenshots/home-android.png)
- [Native small screen — top, 360×640](screenshots/home-small-top.png)
- [Native small screen — scrolled, 360×640](screenshots/home-small-scrolled.png)

These are actual emulator captures, not composites or embedded mockups.

## Visual differences and limits

- Android supplies its own status and gesture bars; the reference uses iPhone
  system chrome and an illustrated device frame.
- Layout spacing and heading size adapt to the viewport. Small/landscape screens
  scroll; large accessibility text wraps. Wider screens cap the content width.
- The supplied PNG is used unchanged, including its own transparent margins and
  decorative details. A separate subtle halftone field decorates the hero card.
- Archivo Black has been synthesized into italic for the wordmark. Its letter
  shapes and the hand-drawn outline icons may differ slightly from the mockup.
- The app uses the exact specified flat palette, without the reference image's
  paper texture, lighting, or neon color variation.
- iOS compatibility is preserved in the code and project structure; iOS has not
  been built or run on this Windows machine.

The existing Java native-access build warning does not block Android builds.
No Flutter upgrade, SDK update, global configuration change, backend work,
camera/gallery integration, additional screens, or GitHub setup was performed.

## File manifest

Created:

```text
lib/app.dart
lib/core/constants/app_assets.dart
lib/core/constants/design_tokens.dart
lib/core/theme/app_colors.dart
lib/core/theme/app_theme.dart
lib/screens/home/home_screen.dart
lib/widgets/information_banner.dart
lib/widgets/mascot_illustration.dart
lib/widgets/neo_button.dart
lib/widgets/neo_container.dart
lib/widgets/neo_icon_button.dart
lib/widgets/receiptify_icon.dart
lib/models/.gitkeep
lib/services/.gitkeep
assets/fonts/ArchivoBlack-Regular.ttf
assets/fonts/ArchivoBlack-OFL.txt
assets/fonts/DMSans-Variable.ttf
assets/fonts/DMSans-OFL.txt
test/home_screen_test.dart
docs/phase-2.md
docs/screenshots/home-android.png
docs/screenshots/home-small-top.png
docs/screenshots/home-small-scrolled.png
```

Modified:

```text
lib/main.dart
pubspec.yaml
README.md
```

Replaced `test/widget_test.dart` with `test/home_screen_test.dart`. The supplied
`assets/images/mascot_running.png` is registered but its file contents are
unchanged. Flutter's generated build output and local package metadata are
updated by the normal build commands. All changes are inside `receiptify`.
