import 'package:flutter/material.dart';

import '../../core/constants/design_tokens.dart';
import '../../core/service_settings_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validation/service_settings_validation.dart';
import '../../models/service_settings.dart';
import '../../services/connection_test_service.dart';
import '../../widgets/discard_changes_dialog.dart';
import '../../widgets/information_banner.dart';
import '../../widgets/mascot_illustration.dart';
import '../../widgets/neo_button.dart';
import '../../widgets/neo_container.dart';
import '../../widgets/neo_icon_button.dart';
import '../../widgets/receipt_form_field.dart';
import '../../widgets/receiptify_icon.dart';
import '../../widgets/screen_entrance.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.store, this.connectionTestService});

  final ServiceSettingsStore? store;
  final ConnectionTestService? connectionTestService;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _url = TextEditingController();
  final _token = TextEditingController();
  final _urlFocus = FocusNode();
  final _tokenFocus = FocusNode();
  final _urlKey = GlobalKey();
  final _tokenKey = GlobalKey();
  late ServiceSettingsStore _store;
  late ConnectionTestService _connectionService;
  late ServiceSettings _saved;
  bool _initialized = false;
  bool _visible = false;
  bool _showErrors = false;
  bool _testing = false;
  bool _acting = false;
  bool _dialogOpen = false;
  bool _allowPop = false;
  String? _feedback;
  bool _feedbackSuccess = false;
  String _previousUrl = '';
  String _previousToken = '';
  int _generation = 0;
  ConnectionTestOperation? _operation;

  ServiceSettings get _draft => ServiceSettings(
    serviceUrl: _url.text.trim(),
    apiToken: _token.text.trim(),
  );
  bool get _dirty =>
      _draft.serviceUrl != _saved.serviceUrl ||
      _draft.apiToken != _saved.apiToken;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final scope = ServiceSettingsScope.maybeOf(context);
    _store = widget.store ?? scope?.store ?? ServiceSettingsStore();
    _connectionService =
        widget.connectionTestService ??
        scope?.connectionTestService ??
        const MockConnectionTestService();
    _saved = _store.value;
    _url.text = _previousUrl = _saved.serviceUrl;
    _token.text = _previousToken = _saved.apiToken;
    _url.addListener(_changed);
    _token.addListener(_changed);
    _initialized = true;
  }

  void _cancelTest() {
    _generation++;
    final operation = _operation;
    _operation = null;
    _testing = false;
    try {
      operation?.cancel();
    } catch (_) {
      /* Invalidation still rejects late results. */
    }
  }

  void _changed() {
    if (!mounted ||
        (_url.text == _previousUrl && _token.text == _previousToken)) {
      return;
    }
    _previousUrl = _url.text;
    _previousToken = _token.text;
    _cancelTest();
    setState(() => _feedback = null);
  }

  Future<bool> _validate() async {
    final urlError = ServiceSettingsValidation.urlError(_url.text);
    final tokenError = ServiceSettingsValidation.tokenError(_token.text);
    setState(() => _showErrors = true);
    if (urlError == null && tokenError == null) return true;
    final reduced = MediaQuery.disableAnimationsOf(context);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return false;
    final target = (urlError != null ? _urlKey : _tokenKey).currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        alignment: 0.15,
        duration: reduced ? Duration.zero : const Duration(milliseconds: 180),
      );
    }
    if (mounted) (urlError != null ? _urlFocus : _tokenFocus).requestFocus();
    return false;
  }

  Future<void> _save() async {
    if (_testing || _acting || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _acting = true;
    try {
      if (!await _validate() || !mounted) return;
      final settings = _draft;
      _url.text = settings.serviceUrl;
      _token.text = settings.apiToken;
      _store.value = _saved = settings;
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _visible = false;
        _feedbackSuccess = true;
        _feedback = 'Settings saved for this session.';
      });
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _test() async {
    if (_testing || _acting || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _acting = true;
    int? generation;
    try {
      if (!await _validate() || !mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      generation = ++_generation;
      setState(() {
        _testing = true;
        _feedback = null;
        _acting = false;
      });
      final operation = _connectionService.start(_draft);
      _operation = operation;
      final result = await operation.result;
      if (!mounted ||
          generation != _generation ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      _operation = null;
      setState(() {
        _testing = false;
        _feedbackSuccess = result == ConnectionTestResult.success;
        _feedback = switch (result) {
          ConnectionTestResult.success => 'Simulated connection successful.',
          ConnectionTestResult.connectionFailure =>
            'Simulated connection failed. Please try again.',
          ConnectionTestResult.timeout =>
            'Simulated connection timed out. Please try again.',
          ConnectionTestResult.authenticationFailure =>
            'Simulated access denied. Check the dummy token.',
          ConnectionTestResult.cancelled => null,
        };
      });
    } catch (_) {
      if (mounted &&
          generation == _generation &&
          ModalRoute.of(context)?.isCurrent == true) {
        setState(() {
          _testing = false;
          _operation = null;
          _feedbackSuccess = false;
          _feedback = 'Simulated connection failed. Please try again.';
        });
      }
    } finally {
      if (mounted && (generation == null || generation == _generation)) {
        setState(() => _acting = false);
      }
    }
  }

  Future<void> _leave() async {
    if (_dialogOpen) return;
    _cancelTest();
    setState(() => _feedback = null);
    FocusManager.instance.primaryFocus?.unfocus();
    if (_dirty) {
      _dialogOpen = true;
      final discard = await showDiscardChangesDialog(
        context,
        message: 'Your changes to these settings will be lost.',
      );
      _dialogOpen = false;
      if (!discard || !mounted) return;
    }
    if (!mounted) return;
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _cancelTest();
    _url.removeListener(_changed);
    _token.removeListener(_changed);
    _url.dispose();
    _token.dispose();
    _urlFocus.dispose();
    _tokenFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_dirty || _allowPop,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) {
        _cancelTest();
      } else {
        _leave();
      }
    },
    child: AnnotatedRegion(
      value: AppTheme.contentOverlay,
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final heroHeight = (constraints.maxHeight * 0.22).clamp(
                110.0,
                190.0,
              );
              return GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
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
                              NeoIconButton(
                                tooltip: 'Back',
                                icon: const ReceiptifyIcon(
                                  ReceiptifyIconData.back,
                                ),
                                onPressed: _leave,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Semantics(
                                  header: true,
                                  child: Text(
                                    'Settings',
                                    style: AppTypography.wordmark.copyWith(
                                      fontSize: 40,
                                      letterSpacing: -1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ScreenEntrance(
                            child: NeoContainer(
                              color: AppColors.lime,
                              radius: NeoTokens.heroRadius,
                              child: SizedBox(
                                height: heroHeight,
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: MascotIllustration(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Service connection',
                            style: AppTypography.wordmark.copyWith(
                              fontSize: 28,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Simulated checks. Use dummy credentials only.',
                            style: AppTypography.body.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 16),
                          ReceiptFormField(
                            key: _urlKey,
                            label: 'Service URL',
                            placeholder: 'Enter server URL',
                            controller: _url,
                            focusNode: _urlFocus,
                            missing: false,
                            message: _showErrors
                                ? ServiceSettingsValidation.urlError(_url.text)
                                : null,
                            keyboardType: TextInputType.url,
                            onSubmitted: () => _tokenFocus.requestFocus(),
                          ),
                          const SizedBox(height: 12),
                          ReceiptFormField(
                            key: _tokenKey,
                            label: 'API token',
                            placeholder: 'Enter dummy token',
                            controller: _token,
                            focusNode: _tokenFocus,
                            missing: false,
                            message: _showErrors
                                ? ServiceSettingsValidation.tokenError(
                                    _token.text,
                                  )
                                : null,
                            obscureText: !_visible,
                            isSecret: true,
                            textInputAction: TextInputAction.done,
                            suffixIcon: IconButton(
                              tooltip: _visible
                                  ? 'Hide API token'
                                  : 'Show API token',
                              icon: ReceiptifyIcon(
                                _visible
                                    ? ReceiptifyIconData.eyeOff
                                    : ReceiptifyIconData.eye,
                                size: 26,
                              ),
                              onPressed: () =>
                                  setState(() => _visible = !_visible),
                            ),
                            onSubmitted: _save,
                          ),
                          const SizedBox(height: 20),
                          if (_feedback != null) ...[
                            Semantics(
                              liveRegion: true,
                              child: InformationBanner(
                                message: _feedback!,
                                icon: ReceiptifyIcon(
                                  _feedbackSuccess
                                      ? ReceiptifyIconData.checkCircle
                                      : ReceiptifyIconData.warning,
                                ),
                                textStyle: AppTypography.body.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          SecondaryButton(
                            label: _testing
                                ? 'Testing connection…'
                                : 'Test connection',
                            icon:
                                _testing &&
                                    !MediaQuery.disableAnimationsOf(context)
                                ? const SizedBox.square(
                                    dimension: 26,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 3,
                                      color: AppColors.ink,
                                    ),
                                  )
                                : const ReceiptifyIcon(ReceiptifyIconData.link),
                            onPressed: _testing || _acting ? null : _test,
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: 'Save settings',
                            labelStyle: AppTypography.button.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                            onPressed: _testing || _acting ? null : _save,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}
