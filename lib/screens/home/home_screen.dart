import 'package:flutter/material.dart';

import '../../core/constants/design_tokens.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/receipt_route.dart';
import '../../models/receipt_image.dart';
import '../../models/receipt_image_failure.dart';
import '../../services/receipt_image_service.dart';
import '../../services/receipt_processing_service.dart';
import '../../widgets/information_banner.dart';
import '../../widgets/mascot_illustration.dart';
import '../../widgets/neo_button.dart';
import '../../widgets/neo_container.dart';
import '../../widgets/neo_icon_button.dart';
import '../../widgets/receiptify_icon.dart';
import '../../widgets/receipt_error_dialog.dart';
import '../preview/preview_screen.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.imageService,
    this.processingService = const MockReceiptProcessingService(),
  });

  final ReceiptImageService? imageService;
  final ReceiptProcessingService processingService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ReceiptImageService _imageService =
      widget.imageService ?? ImagePickerReceiptService();
  bool _busy = true;
  bool _settingsOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recoverLostImage());
  }

  Future<void> _openPreview(ReceiptImage image) =>
      Navigator.of(context).push<void>(
        receiptRoute(
          context,
          PreviewScreen(
            image: image,
            imageService: _imageService,
            processingService: widget.processingService,
          ),
          '/preview',
        ),
      );

  Future<void> _recoverLostImage() async {
    if (!mounted) return;
    ReceiptImageSource? retry;
    try {
      final image = await _imageService.recoverLostImage();
      if (image != null && mounted) await _openPreview(image);
    } on ReceiptImageFailure catch (failure) {
      if (mounted) retry = await showReceiptImageError(context, failure);
    } catch (_) {
      if (mounted) {
        retry = await showReceiptImageError(
          context,
          const ReceiptImageFailure(
            ReceiptImageFailureKind.unexpected,
            source: ReceiptImageSource.gallery,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (retry != null && mounted) await _pickImage(retry);
  }

  Future<void> _pickImage(ReceiptImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    ReceiptImageSource? retry;
    try {
      final image = await _imageService.pick(source);
      if (image != null && mounted) await _openPreview(image);
    } on ReceiptImageFailure catch (failure) {
      if (mounted) retry = await showReceiptImageError(context, failure);
    } catch (_) {
      if (mounted) {
        retry = await showReceiptImageError(
          context,
          ReceiptImageFailure(
            ReceiptImageFailureKind.unexpected,
            source: source,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (retry != null && mounted) await _pickImage(retry);
  }

  Future<void> _openSettings() async {
    if (_settingsOpen || _busy || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    setState(() => _settingsOpen = true);
    try {
      await Navigator.of(context).push<void>(
        receiptRoute<void>(context, const SettingsScreen(), '/settings'),
      );
    } finally {
      if (mounted) setState(() => _settingsOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final contentWidth = (constraints.maxWidth - 40).clamp(
              0.0,
              NeoTokens.maxContentWidth,
            );
            final shortScreen = constraints.maxHeight < 700;
            final sectionGap = shortScreen
                ? AppSpacing.lg
                : (constraints.maxHeight * 0.035).clamp(
                    AppSpacing.xl,
                    AppSpacing.xxxl,
                  );
            final headingSize = (contentWidth * 0.126).clamp(32.0, 48.0);
            return SingleChildScrollView(
              key: const ValueKey('home-scroll'),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                shortScreen ? AppSpacing.lg : AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xxl,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: NeoTokens.maxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: const Padding(
                                  padding: EdgeInsets.only(right: 6, bottom: 4),
                                  child: Text(
                                    'Receiptify',
                                    style: AppTypography.wordmark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          NeoIconButton(
                            tooltip: 'Settings',
                            icon: const ReceiptifyIcon(
                              ReceiptifyIconData.settings,
                              size: 30,
                            ),
                            onPressed: _busy || _settingsOpen
                                ? null
                                : _openSettings,
                          ),
                        ],
                      ),
                      SizedBox(height: sectionGap),
                      Padding(
                        padding: const EdgeInsets.only(right: 4, bottom: 4),
                        child: NeoContainer(
                          color: AppColors.lime,
                          radius: NeoTokens.heroRadius,
                          child: AspectRatio(
                            aspectRatio: shortScreen ? 1.6 : 1.42,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                NeoTokens.heroRadius - NeoTokens.borderWidth,
                              ),
                              child: const Stack(
                                fit: StackFit.expand,
                                children: [
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: _HalftonePainter(),
                                    ),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.all(8),
                                    child: MascotIllustration(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: sectionGap),
                      Semantics(
                        header: true,
                        child: Text(
                          'Scan a receipt',
                          textAlign: TextAlign.center,
                          style: AppTypography.heading.copyWith(
                            fontSize: headingSize,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const Text(
                        'Capture one receipt at a time.',
                        textAlign: TextAlign.center,
                        style: AppTypography.body,
                      ),
                      SizedBox(height: sectionGap + AppSpacing.xs),
                      PrimaryButton(
                        label: 'Take photo',
                        icon: const ReceiptifyIcon(ReceiptifyIconData.camera),
                        onPressed: _busy
                            ? null
                            : () => _pickImage(ReceiptImageSource.camera),
                      ),
                      SizedBox(
                        height: shortScreen ? AppSpacing.md : AppSpacing.lg,
                      ),
                      SecondaryButton(
                        label: 'Choose from gallery',
                        icon: const ReceiptifyIcon(ReceiptifyIconData.gallery),
                        onPressed: _busy
                            ? null
                            : () => _pickImage(ReceiptImageSource.gallery),
                      ),
                      SizedBox(height: sectionGap),
                      const InformationBanner(
                        message: 'Keep all four corners in view.',
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HalftonePainter extends CustomPainter {
  const _HalftonePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.ink;
    // A rising field of dots, kept to the bottom edge of the illustration.
    for (var x = 8.0; x < size.width; x += 7) {
      for (var y = size.height * 0.65; y < size.height; y += 7) {
        final depth = ((y / size.height - 0.65) / 0.35).clamp(0.0, 1.0);
        final slope = (x / size.width * 0.75 + depth * 0.6 - 0.65).clamp(
          0.0,
          1.0,
        );
        if (slope > 0) {
          canvas.drawCircle(Offset(x, y), slope * 1.6, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_HalftonePainter oldDelegate) => false;
}
