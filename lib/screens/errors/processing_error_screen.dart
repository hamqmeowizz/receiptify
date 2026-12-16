import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/design_tokens.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/receipt_route.dart';
import '../../models/receipt_image.dart';
import '../../models/receipt_processing_failure.dart';
import '../../widgets/mascot_illustration.dart';
import '../../widgets/neo_button.dart';
import '../../widgets/neo_container.dart';
import '../../widgets/neo_icon_button.dart';
import '../../widgets/receiptify_icon.dart';
import '../../widgets/screen_entrance.dart';
import '../settings/settings_screen.dart';

enum ProcessingErrorAction { retry, changePhoto }

class ProcessingErrorScreen extends StatefulWidget {
  const ProcessingErrorScreen({
    super.key,
    required this.image,
    required this.failure,
    this.isMock = false,
  });

  final ReceiptImage image;
  final ReceiptProcessingFailure failure;
  final bool isMock;

  @override
  State<ProcessingErrorScreen> createState() => _ProcessingErrorScreenState();
}

class _ProcessingErrorScreenState extends State<ProcessingErrorScreen> {
  bool _settingsOpen = false;
  bool _returned = false;

  void _return([ProcessingErrorAction? action]) {
    if (_returned ||
        _settingsOpen ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _returned = true;
    Navigator.pop(context, action);
  }

  Future<void> _settings() async {
    if (_settingsOpen ||
        _returned ||
        ModalRoute.of(context)?.isCurrent != true) {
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
    final extraction =
        widget.failure == ReceiptProcessingFailure.invalidResponse;
    final authentication =
        widget.failure == ReceiptProcessingFailure.authentication;
    final title = extraction
        ? "Couldn't read receipt"
        : authentication
        ? 'Access denied'
        : "Can't reach server";
    final message = extraction
        ? 'Try better lighting and a clearer photo. Keep all four receipt corners visible.'
        : authentication
        ? 'The API token may be invalid. Check it in Settings, then try again.'
        : widget.failure == ReceiptProcessingFailure.timeout
        ? 'The connection timed out. Check your connection and try again.'
        : 'Check your connection and try again.';
    final asset = extraction
        ? AppAssets.extractionErrorMascot
        : authentication
        ? AppAssets.authenticationErrorMascot
        : AppAssets.connectionErrorMascot;
    return AnnotatedRegion(
      value: AppTheme.contentOverlay,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 700;
              final heroHeight = compact
                  ? (constraints.maxHeight * 0.24).clamp(80.0, 170.0)
                  : (constraints.maxHeight * 0.32).clamp(130.0, 265.0);
              final content = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: NeoIconButton(
                      tooltip: 'Back to Preview',
                      icon: const ReceiptifyIcon(ReceiptifyIconData.back),
                      onPressed: () => _return(),
                    ),
                  ),
                  SizedBox(height: compact ? 8 : 20),
                  ScreenEntrance(
                    child: NeoContainer(
                      color: AppColors.lime,
                      radius: NeoTokens.heroRadius,
                      child: SizedBox(
                        height: heroHeight,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Padding(
                                padding: EdgeInsets.all(compact ? 6 : 16),
                                child: MascotIllustration(
                                  asset: asset,
                                  imageKey: const ValueKey('error-mascot'),
                                ),
                              ),
                            ),
                            // The new artwork already includes disconnected/question symbols.
                            // Authentication alone needs an additional, separate lock cue.
                            if (authentication)
                              Positioned(
                                right: 12,
                                bottom: 12,
                                child: NeoContainer(
                                  key: const ValueKey('authentication-lock'),
                                  color: AppColors.ivory,
                                  radius: 26,
                                  padding: EdgeInsets.all(compact ? 8 : 12),
                                  child: ReceiptifyIcon(
                                    ReceiptifyIconData.lock,
                                    size: compact ? 24 : 32,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 12 : 28),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: extraction ? 20 : 0,
                    ),
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: AppTypography.wordmark.copyWith(
                          fontSize: compact ? 28 : 32,
                          letterSpacing: -1,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 8 : 16),
                  Text(
                    message,
                    key: const ValueKey('error-explanation'),
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(
                      fontSize: compact ? 16 : 18,
                    ),
                  ),
                  if (widget.isMock)
                    Padding(
                      padding: EdgeInsets.only(top: compact ? 8 : 12),
                      child: Text(
                        'Simulated error',
                        textAlign: TextAlign.center,
                        style: AppTypography.body.copyWith(fontSize: 12),
                      ),
                    ),
                ],
              );
              final actions = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PrimaryButton(
                    label: authentication
                        ? 'Open settings'
                        : extraction
                        ? 'Try again'
                        : 'Retry',
                    icon: ReceiptifyIcon(
                      authentication
                          ? ReceiptifyIconData.settings
                          : ReceiptifyIconData.refresh,
                    ),
                    onPressed: _settingsOpen || _returned
                        ? null
                        : authentication
                        ? _settings
                        : () => _return(ProcessingErrorAction.retry),
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    label: extraction
                        ? 'Change photo'
                        : authentication
                        ? 'Retry'
                        : 'Open settings',
                    icon: ReceiptifyIcon(
                      extraction
                          ? ReceiptifyIconData.gallery
                          : authentication
                          ? ReceiptifyIconData.refresh
                          : ReceiptifyIconData.settings,
                    ),
                    onPressed: _settingsOpen || _returned
                        ? null
                        : extraction
                        ? () => _return(ProcessingErrorAction.changePhoto)
                        : authentication
                        ? () => _return(ProcessingErrorAction.retry)
                        : _settings,
                  ),
                ],
              );
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  compact ? 12 : 20,
                  20,
                  compact ? 20 : 24,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: NeoTokens.maxContentWidth,
                    ),
                    child: compact
                        ? SingleChildScrollView(
                            key: const ValueKey('processing-error-scroll'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                content,
                                const SizedBox(height: 16),
                                actions,
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  key: const ValueKey(
                                    'processing-error-scroll',
                                  ),
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: content,
                                ),
                              ),
                              const SizedBox(height: 24),
                              actions,
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
