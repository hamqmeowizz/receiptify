import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/constants/design_tokens.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'screens/home/home_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'services/receipt_image_service.dart';
import 'services/receipt_processing_service.dart';
import 'services/connection_test_service.dart';
import 'models/service_settings.dart';
import 'core/service_settings_scope.dart';

class ReceiptifyApp extends StatefulWidget {
  // Backend composition point: inject real service adapters here. Share an
  // explicitly created settingsStore with the processing adapter so each new
  // operation can snapshot its saved configuration; do not read BuildContext
  // or inherit mock timers inside a transport implementation.
  const ReceiptifyApp({
    super.key,
    this.imageService,
    this.processingService = const MockReceiptProcessingService(),
    this.settingsStore,
    this.connectionTestService = const MockConnectionTestService(),
  });

  final ReceiptImageService? imageService;
  final ReceiptProcessingService processingService;
  final ServiceSettingsStore? settingsStore;
  final ConnectionTestService connectionTestService;

  @override
  State<ReceiptifyApp> createState() => _ReceiptifyAppState();
}

class _ReceiptifyAppState extends State<ReceiptifyApp> {
  late final _settingsStore = widget.settingsStore ?? ServiceSettingsStore();

  @override
  void dispose() {
    _settingsStore.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ServiceSettingsScope(
      store: _settingsStore,
      connectionTestService: widget.connectionTestService,
      child: MaterialApp(
        title: 'Receiptify',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: _StartupScreen(
          imageService: widget.imageService,
          processingService: widget.processingService,
        ),
      ),
    );
  }
}

/// Startup is a single root route. Once replaced, the splash is disposed and
/// cannot be reached by Back, a rebuild, or a background/resume cycle.
class _StartupScreen extends StatefulWidget {
  const _StartupScreen({this.imageService, required this.processingService});

  final ReceiptImageService? imageService;
  final ReceiptProcessingService processingService;

  @override
  State<_StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<_StartupScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _homeOpacity =
      AnimationController(vsync: this, duration: MotionTokens.splashTransition)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            setState(() => _transitionFinished = true);
          }
        });
  bool _showHome = false;
  bool _transitionFinished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_showHome && MediaQuery.disableAnimationsOf(context)) {
      _homeOpacity.value = 1;
    }
  }

  void _openHome() {
    if (_showHome) return;
    setState(() => _showHome = true);
    if (MediaQuery.disableAnimationsOf(context)) {
      _homeOpacity.value = 1;
    } else {
      _homeOpacity.forward();
    }
  }

  @override
  void dispose() {
    _homeOpacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: _showHome ? AppColors.ivory : AppColors.lime,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarContrastEnforced: false,
      ),
      child: ColoredBox(
        color: AppColors.lime,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!_transitionFinished)
              ExcludeSemantics(
                excluding: _showHome,
                child: SplashScreen(
                  key: const ValueKey('splash'),
                  onCompleted: _openHome,
                ),
              ),
            if (_showHome)
              FadeTransition(
                opacity: _homeOpacity.drive(CurveTween(curve: Curves.easeOut)),
                child: HomeScreen(
                  key: const ValueKey('home'),
                  imageService: widget.imageService,
                  processingService: widget.processingService,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
