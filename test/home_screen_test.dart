import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:receiptify/app.dart';
import 'package:receiptify/core/constants/app_assets.dart';
import 'package:receiptify/core/constants/design_tokens.dart';
import 'package:receiptify/screens/home/home_screen.dart';
import 'package:receiptify/screens/settings/settings_screen.dart';
import 'package:receiptify/widgets/mascot_illustration.dart';
import 'package:receiptify/widgets/neo_button.dart';

import 'support/fake_receipt_image_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final headings = FontLoader('ArchivoBlack')
      ..addFont(rootBundle.load('assets/fonts/ArchivoBlack-Regular.ttf'));
    final body = FontLoader('DMSans')
      ..addFont(rootBundle.load('assets/fonts/DMSans-Variable.ttf'));
    await Future.wait([headings.load(), body.load()]);
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    bool reduceMotion = true,
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reduceMotion);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(
      ReceiptifyApp(imageService: FakeReceiptImageService()),
    );
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage(AppAssets.runningMascot),
        tester.element(find.byType(MaterialApp)),
      );
    });
    await tester.pump();
    await tester.pump(MotionTokens.splashEntrance);
    await tester.pump();
    await tester.pump(MotionTokens.splashTransition);
    await tester.pump();
    await tester.pump();
  }

  testWidgets(
    'Home shows the approved copy and successfully decodes the mascot',
    (tester) async {
      await pumpHome(tester);

      for (final text in [
        'Receiptify',
        'Scan a receipt',
        'Capture one receipt at a time.',
        'Take photo',
        'Choose from gallery',
        'Keep all four corners in view.',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      final mascot = find.byKey(const ValueKey('running-mascot'));
      expect(tester.widget<Image>(mascot).fit, BoxFit.contain);
      expect(
        tester
            .widget<RawImage>(
              find.descendant(of: mascot, matching: find.byType(RawImage)),
            )
            .image,
        isNotNull,
      );
      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(
        tester
            .widget<MaterialApp>(find.byType(MaterialApp))
            .debugShowCheckedModeBanner,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final action in <String, String>{
    'Take photo': 'Camera capture',
    'Choose from gallery': 'Gallery selection',
    'Settings': 'Settings',
  }.entries) {
    testWidgets('${action.key} cancellation or settings keeps Home visible', (
      tester,
    ) async {
      await pumpHome(tester);
      final target = action.key == 'Settings'
          ? find.byTooltip('Settings')
          : find.text(action.key);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();

      if (action.key == 'Settings') {
        expect(find.byType(SettingsScreen), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
      } else {
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byType(Dialog), findsNothing);
      }
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [
    const Size(320, 568),
    const Size(360, 640),
    const Size(393, 852),
    const Size(430, 932),
    const Size(800, 1024),
    const Size(640, 360),
  ]) {
    testWidgets('Home remains usable at ${size.width} x ${size.height}', (
      tester,
    ) async {
      await pumpHome(tester, size: size);
      expect(tester.takeException(), isNull);

      final gallery = find.text('Choose from gallery');
      await tester.ensureVisible(gallery);
      await tester.tap(gallery);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      final tip = find.text('Keep all four corners in view.');
      await tester.ensureVisible(tip);
      await tester.pumpAndSettle();
      expect(tester.getRect(tip).bottom, lessThanOrEqualTo(size.height));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Large accessibility text wraps without overflow', (
    tester,
  ) async {
    await pumpHome(tester, size: const Size(320, 568), textScale: 2);
    await tester.ensureVisible(find.text('Choose from gallery'));
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Controls expose labelled accessible actions and large targets', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester);

    for (final label in ['Settings', 'Take photo', 'Choose from gallery']) {
      final target = find.bySemanticsLabel(label);
      final node = tester.getSemantics(target);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(node.getSemanticsData().flagsCollection.isButton, isTrue);
      expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
    }
    semantics.dispose();
  });

  testWidgets('Reduced motion stops floating and removes press transitions', (
    tester,
  ) async {
    await pumpHome(tester);
    final floatingTransform = find.descendant(
      of: find.byType(MascotIllustration),
      matching: find.byType(Transform),
    );
    final before = tester
        .widget<Transform>(floatingTransform)
        .transform
        .clone();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<Transform>(floatingTransform).transform, before);
    final pressTransitions = tester.widgetList<AnimatedContainer>(
      find.descendant(
        of: find.byType(NeoPressable),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(
      pressTransitions.every((widget) => widget.duration == Duration.zero),
      isTrue,
    );
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets(
    'Mascot floats normally and stops when reduced motion is enabled',
    (tester) async {
      await pumpHome(tester, reduceMotion: false);
      final floatingTransform = find.descendant(
        of: find.byType(MascotIllustration),
        matching: find.byType(Transform),
      );
      final before = tester
          .widget<Transform>(floatingTransform)
          .transform
          .clone();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        tester.widget<Transform>(floatingTransform).transform,
        isNot(before),
      );

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpAndSettle();
      final stopped = tester
          .widget<Transform>(floatingTransform)
          .transform
          .clone();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<Transform>(floatingTransform).transform, stopped);
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );

  testWidgets('A held button moves towards its shadow and cancels cleanly', (
    tester,
  ) async {
    await pumpHome(tester, reduceMotion: false);
    final primary = find.byType(PrimaryButton);
    expect(tester.widget<PrimaryButton>(primary).onPressed, isNotNull);
    final animatedFace = find.descendant(
      of: primary,
      matching: find.byType(AnimatedContainer),
    );
    final gesture = await tester.startGesture(tester.getCenter(primary));
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      tester
          .widget<AnimatedContainer>(animatedFace)
          .transform!
          .getTranslation()
          .x,
      4,
    );
    await gesture.cancel();
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester
          .widget<AnimatedContainer>(animatedFace)
          .transform!
          .getTranslation()
          .x,
      0,
    );
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Both actions fit on a short screen at the default text size', (
    tester,
  ) async {
    await pumpHome(tester, size: const Size(360, 640));
    for (final type in [PrimaryButton, SecondaryButton]) {
      final bounds = tester.getRect(find.byType(type));
      expect(bounds.top, greaterThanOrEqualTo(0));
      expect(bounds.bottom, lessThanOrEqualTo(616));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Regular Home retains the approved hero ratio and spacing', (
    tester,
  ) async {
    await pumpHome(tester);
    final hero = find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byType(AspectRatio),
    );
    expect(tester.widget<AspectRatio>(hero).aspectRatio, 1.42);
    final buttonGap =
        tester.getRect(find.byType(SecondaryButton)).top -
        tester.getRect(find.byType(PrimaryButton)).bottom;
    expect(buttonGap, 16);
  });
}
