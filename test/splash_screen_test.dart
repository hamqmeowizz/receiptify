import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:receiptify/app.dart';
import 'package:receiptify/core/constants/app_assets.dart';
import 'package:receiptify/core/constants/design_tokens.dart';
import 'package:receiptify/core/theme/app_colors.dart';
import 'package:receiptify/screens/home/home_screen.dart';
import 'package:receiptify/screens/splash/splash_screen.dart';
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

  Future<void> startApp(
    WidgetTester tester, {
    bool reduceMotion = false,
    Size size = const Size(393, 852),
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
  }

  Future<void> finishStartup(WidgetTester tester) async {
    await tester.pump(MotionTokens.splashEntrance);
    await tester.pump();
    await tester.pump(MotionTokens.splashTransition);
    await tester.pump();
  }

  testWidgets('Startup shows only the lime mascot and branded wordmark', (
    tester,
  ) async {
    await startApp(tester);
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.text('Receiptify'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
    expect(find.byType(NeoPressable), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, AppColors.lime);
    final mascot = find.byKey(const ValueKey('splash-mascot'));
    expect(tester.widget<Image>(mascot).fit, BoxFit.contain);
    expect(
      tester
          .widget<RawImage>(
            find.descendant(of: mascot, matching: find.byType(RawImage)),
          )
          .image,
      isNotNull,
    );
    final composition = tester.getRect(
      find.descendant(
        of: find.byType(SplashScreen),
        matching: find.byType(Column),
      ),
    );
    expect(composition.center.dx, closeTo(393 / 2, 1));
    expect(composition.center.dy, closeTo(852 / 2, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Entrance gently scales the mascot and reveals the wordmark', (
    tester,
  ) async {
    await startApp(tester);
    final scale = find.byKey(const ValueKey('splash-mascot-scale'));
    final fade = find.byKey(const ValueKey('splash-wordmark-fade'));
    final slide = find.descendant(
      of: find.byType(SplashScreen),
      matching: find.byType(SlideTransition),
    );
    expect(
      tester.widget<ScaleTransition>(scale).scale.value,
      closeTo(0.92, 0.001),
    );
    expect(tester.widget<FadeTransition>(fade).opacity.value, 0);
    expect(tester.widget<SlideTransition>(slide).position.value.dy, 0.18);
    await tester.pump(const Duration(milliseconds: 1000));
    expect(
      tester.widget<ScaleTransition>(scale).scale.value,
      inInclusiveRange(1, 1.02),
    );
    expect(tester.widget<FadeTransition>(fade).opacity.value, greaterThan(0.8));
    expect(
      tester.widget<SlideTransition>(slide).position.value.dy,
      lessThan(0.03),
    );
    expect(find.byType(HomeScreen), findsNothing);
    await tester.pump(const Duration(milliseconds: 566));
    await tester.pump();
    await tester.pump(
      MotionTokens.splashTransition + const Duration(milliseconds: 16),
    );
    await tester.pump();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home is the root; Back cannot reveal the startup splash', (
    tester,
  ) async {
    await startApp(tester, reduceMotion: true);
    await finishStartup(tester);
    final navigator = Navigator.of(tester.element(find.byType(HomeScreen)));
    expect(navigator.canPop(), isFalse);
    expect(await navigator.maybePop(), isFalse);
    await tester.pump();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);

    navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Temporary test route')),
      ),
    );
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Backgrounding and resuming Home does not replay startup', (
    tester,
  ) async {
    await startApp(tester, reduceMotion: true);
    await finishStartup(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('Reduced motion skips entrance and transition without a delay', (
    tester,
  ) async {
    await startApp(tester, reduceMotion: true);
    // Frame pumps only: no simulated elapsed animation time or loading timer.
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Enabling reduced motion during entrance immediately opens Home',
    (tester) async {
      await startApp(tester);
      await tester.pump(const Duration(milliseconds: 400));
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(SplashScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(360, 640),
    const Size(640, 360),
    const Size(800, 1024),
  ]) {
    testWidgets('Splash fits $size with large text and no overflow', (
      tester,
    ) async {
      await startApp(tester, size: size, textScale: 2);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      final wordmark = tester.getRect(find.text('Receiptify'));
      expect(wordmark.left, greaterThanOrEqualTo(0));
      expect(wordmark.right, lessThanOrEqualTo(size.width));
      expect(wordmark.bottom, lessThanOrEqualTo(size.height));
      await finishStartup(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Disposing startup before completion causes no late navigation', (
    tester,
  ) async {
    await startApp(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(HomeScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
