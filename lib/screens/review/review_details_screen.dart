import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/design_tokens.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/receipt_route.dart';
import '../../core/validation/receipt_validation.dart';
import '../../models/receipt_data.dart';
import '../../models/receipt_image_failure.dart';
import '../../widgets/discard_changes_dialog.dart';
import '../../widgets/information_banner.dart';
import '../../widgets/neo_button.dart';
import '../../widgets/neo_container.dart';
import '../../widgets/neo_icon_button.dart';
import '../../widgets/receipt_error_dialog.dart';
import '../../widgets/receipt_form_field.dart';
import '../../widgets/receipt_photo.dart';
import '../../widgets/receiptify_icon.dart';
import '../preview/receipt_image_viewer.dart';
import '../summary/summary_screen.dart';

class ReviewDetailsScreen extends StatefulWidget {
  const ReviewDetailsScreen({super.key, required this.session});

  final ReceiptReviewSession session;

  @override
  State<ReviewDetailsScreen> createState() => _ReviewDetailsScreenState();
}

class _ReviewDetailsScreenState extends State<ReviewDetailsScreen> {
  final Map<ReceiptField, TextEditingController> _controllers = {};
  final Map<ReceiptField, FocusNode> _focus = {};
  final Map<ReceiptField, GlobalKey> _fieldKeys = {};
  late final Set<ReceiptField> _originalMissing;
  late Map<ReceiptField, String> _savedValues;
  bool _showRequired = false;
  bool _allowPop = false;
  bool _discardOpen = false;
  bool _datePickerOpen = false;
  bool _viewerOpen = false;
  bool _imageErrorReported = false;
  bool _initializing = true;
  bool _summaryOpen = false;

  @override
  void initState() {
    super.initState();
    final values = ReceiptValidation.initialValues(widget.session.extraction);
    _originalMissing = values.entries
        .where((entry) => entry.value.isEmpty)
        .map((entry) => entry.key)
        .toSet();
    final confirmed = widget.session.confirmed;
    if (confirmed != null) {
      values.addAll({
        ReceiptField.merchant: confirmed.merchant,
        ReceiptField.date: ReceiptValidation.formatDate(confirmed.date),
        ReceiptField.currency: confirmed.currency,
        ReceiptField.total: confirmed.total,
        ReceiptField.receiptNumber: confirmed.receiptNumber,
      });
    }
    for (final field in ReceiptField.values) {
      _controllers[field] = TextEditingController(text: values[field])
        ..addListener(_draftChanged);
      _focus[field] = FocusNode()
        ..addListener(() {
          if (!_initializing && !_focus[field]!.hasFocus && mounted) {
            _normalize(field);
          }
        });
      _fieldKeys[field] = GlobalKey();
    }
    _savedValues = _snapshot();
    _initializing = false;
  }

  Map<ReceiptField, String> _snapshot() => {
    for (final field in ReceiptField.values)
      field: ReceiptValidation.normalize(field, _controllers[field]!.text),
  };

  bool get _dirty {
    final current = _snapshot();
    return ReceiptField.values.any(
      (field) => current[field] != _savedValues[field],
    );
  }

  int get _attentionCount => ReceiptField.values
      .where(
        (field) =>
            ReceiptValidation.error(field, _controllers[field]!.text) != null,
      )
      .length;

  void _draftChanged() {
    if (_initializing || !mounted) return;
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    setState(() {});
  }

  void _normalize(ReceiptField field) {
    final controller = _controllers[field]!;
    final normalized = ReceiptValidation.normalize(field, controller.text);
    if (normalized != controller.text) {
      controller.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }
  }

  Future<void> _chooseDate() async {
    if (_datePickerOpen) return;
    _datePickerOpen = true;
    FocusManager.instance.primaryFocus?.unfocus();
    final initial =
        ReceiptValidation.parseDate(_controllers[ReceiptField.date]!.text) ??
        DateTime.now();
    final selected = await showDialog<DateTime>(
      context: context,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (dialogContext) => Theme(
        data: Theme.of(dialogContext).copyWith(
          datePickerTheme: DatePickerThemeData(
            backgroundColor: AppColors.ivory,
            headerBackgroundColor: AppColors.lime,
            headerForegroundColor: AppColors.ink,
            cancelButtonStyle: TextButton.styleFrom(
              foregroundColor: AppColors.ink,
            ),
            confirmButtonStyle: TextButton.styleFrom(
              foregroundColor: AppColors.ink,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NeoTokens.radius),
              side: const BorderSide(
                color: AppColors.ink,
                width: NeoTokens.borderWidth,
              ),
            ),
          ),
        ),
        child: DatePickerDialog(
          initialDate: initial,
          firstDate: DateTime(1),
          lastDate: DateTime(9999, 12, 31),
          helpText: 'Select receipt date',
          confirmText: 'Use date',
        ),
      ),
    );
    _datePickerOpen = false;
    if (selected != null && mounted) {
      _controllers[ReceiptField.date]!.text = ReceiptValidation.formatDate(
        selected,
      );
    }
  }

  Future<void> _openViewer() async {
    if (_viewerOpen) return;
    _viewerOpen = true;
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push(
      receiptRoute(
        context,
        ReceiptImageViewer(image: widget.session.image),
        '/receipt-image',
      ),
    );
    _viewerOpen = false;
  }

  Future<void> _imageLoadFailed() async {
    if (_imageErrorReported || !mounted) return;
    _imageErrorReported = true;
    await showReceiptImageError(
      context,
      ReceiptImageFailure(
        ReceiptImageFailureKind.loadingFailed,
        source: widget.session.image.source,
      ),
    );
  }

  Future<void> _leave() async {
    if (_discardOpen || !mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_dirty) {
      _discardOpen = true;
      final discard = await showDiscardChangesDialog(context);
      _discardOpen = false;
      if (!discard || !mounted) return;
    }
    if (!mounted) return;
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  Future<void> _confirm() async {
    if (_summaryOpen || ModalRoute.of(context)?.isCurrent != true) return;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    for (final field in ReceiptField.values) {
      _normalize(field);
    }
    ReceiptField? firstInvalid;
    for (final field in ReceiptField.values) {
      if (ReceiptValidation.error(field, _controllers[field]!.text) != null) {
        firstInvalid = field;
        break;
      }
    }
    if (firstInvalid != null) {
      setState(() => _showRequired = true);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final target = _fieldKeys[firstInvalid]!.currentContext;
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(
          target,
          alignment: 0.15,
          duration: reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
        );
      }
      if (mounted) _focus[firstInvalid]!.requestFocus();
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      widget.session.confirmed = ConfirmedReceipt(
        merchant: _controllers[ReceiptField.merchant]!.text,
        date: ReceiptValidation.parseDate(
          _controllers[ReceiptField.date]!.text,
        )!,
        currency: _controllers[ReceiptField.currency]!.text,
        total: ReceiptValidation.formatTotal(
          _controllers[ReceiptField.total]!.text,
        )!,
        receiptNumber: _controllers[ReceiptField.receiptNumber]!.text,
      );
      _savedValues = _snapshot();
      _showRequired = false;
    });
    _summaryOpen = true;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    try {
      await Navigator.of(context).push<void>(
        receiptRoute<void>(
          context,
          SummaryScreen(session: widget.session),
          '/summary',
        ),
      );
    } finally {
      if (mounted) setState(() => _summaryOpen = false);
    }
  }

  void _submitted(ReceiptField field) {
    _normalize(field);
    if (field == ReceiptField.receiptNumber) {
      _confirm();
    } else {
      _focus[ReceiptField.values[field.index + 1]]!.requestFocus();
    }
  }

  Widget _field(ReceiptField field, String label, String placeholder) {
    final value = _controllers[field]!.text;
    final missing = value.trim().isEmpty;
    final error = ReceiptValidation.error(field, value);
    final message = missing && _originalMissing.contains(field)
        ? (_showRequired
              ? "Couldn't read this field. $error"
              : "Couldn't read this field.")
        : error;
    return ReceiptFormField(
      key: _fieldKeys[field],
      label: label,
      placeholder: placeholder,
      controller: _controllers[field]!,
      focusNode: _focus[field]!,
      missing: missing,
      message: message,
      keyboardType: switch (field) {
        ReceiptField.date => TextInputType.datetime,
        ReceiptField.total => const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        _ => TextInputType.text,
      },
      textInputAction: field == ReceiptField.receiptNumber
          ? TextInputAction.done
          : TextInputAction.next,
      onSubmitted: () => _submitted(field),
      onTap: field == ReceiptField.date ? _chooseDate : null,
      inputFormatters: field == ReceiptField.currency
          ? [
              TextInputFormatter.withFunction((oldValue, newValue) {
                final upper = newValue.text.toUpperCase();
                return TextEditingValue(
                  text: upper,
                  selection: TextSelection.collapsed(offset: upper.length),
                );
              }),
            ]
          : null,
      suffixIcon: field == ReceiptField.date
          ? IconButton(
              tooltip: 'Choose receipt date',
              icon: const ReceiptifyIcon(ReceiptifyIconData.calendar, size: 24),
              onPressed: _chooseDate,
            )
          : null,
    );
  }

  @override
  void dispose() {
    _initializing = true;
    for (final controller in _controllers.values) {
      controller.removeListener(_draftChanged);
      controller.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = _attentionCount;
    return PopScope(
      canPop: !_dirty || _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: AnnotatedRegion(
        value: AppTheme.contentOverlay,
        child: Scaffold(
          body: SafeArea(
            child: GestureDetector(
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
                              tooltip: 'Back to Preview',
                              icon: const ReceiptifyIcon(
                                ReceiptifyIconData.back,
                              ),
                              onPressed: _leave,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Review details',
                                    style: AppTypography.wordmark.copyWith(
                                      fontSize: 34,
                                      letterSpacing: -1.2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final thumbnailWidth = (constraints.maxWidth * 0.28)
                                .clamp(80.0, 112.0);
                            return Row(
                              children: [
                                NeoContainer(
                                  color: AppColors.ink,
                                  radius: 14,
                                  showShadow: false,
                                  padding: const EdgeInsets.all(3),
                                  child: SizedBox(
                                    width: thumbnailWidth,
                                    height: thumbnailWidth * 1.18,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: ReceiptPhoto(
                                        image: widget.session.image,
                                        onLoadFailed: _imageLoadFailed,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      SecondaryButton(
                                        label: 'View receipt',
                                        labelStyle: AppTypography.button
                                            .copyWith(
                                              fontSize: 18,
                                              letterSpacing: -0.4,
                                            ),
                                        icon: const ReceiptifyIcon(
                                          ReceiptifyIconData.expand,
                                          size: 24,
                                        ),
                                        iconTrailing: true,
                                        minHeight: 48,
                                        onPressed: _openViewer,
                                      ),
                                      if (widget.session.isMock)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6,
                                          ),
                                          child: Text(
                                            'Mock data',
                                            textAlign: TextAlign.right,
                                            style: AppTypography.body.copyWith(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        if (count > 0) ...[
                          InformationBanner(
                            message: count == 1
                                ? '1 field needs review'
                                : '$count fields need review',
                            icon: const ReceiptifyIcon(
                              ReceiptifyIconData.warning,
                              size: 28,
                            ),
                            textStyle: AppTypography.wordmark.copyWith(
                              fontSize: 18,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        _field(
                          ReceiptField.merchant,
                          'Merchant',
                          'Enter merchant name',
                        ),
                        const SizedBox(height: 10),
                        _field(ReceiptField.date, 'Date', 'YYYY-MM-DD'),
                        const SizedBox(height: 10),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final stack =
                                constraints.maxWidth < 300 ||
                                MediaQuery.textScalerOf(context).scale(18) > 25;
                            final currency = _field(
                              ReceiptField.currency,
                              'Currency',
                              'e.g. MYR',
                            );
                            final total = _field(
                              ReceiptField.total,
                              'Total',
                              'Enter total',
                            );
                            return stack
                                ? Column(
                                    children: [
                                      currency,
                                      const SizedBox(height: 10),
                                      total,
                                    ],
                                  )
                                : Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: currency),
                                      const SizedBox(width: 16),
                                      Expanded(child: total),
                                    ],
                                  );
                          },
                        ),
                        const SizedBox(height: 10),
                        _field(
                          ReceiptField.receiptNumber,
                          'Receipt number',
                          'Enter receipt number',
                        ),
                        const SizedBox(height: 24),
                        PrimaryButton(
                          label: 'Confirm details',
                          onPressed: _summaryOpen ? null : _confirm,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
