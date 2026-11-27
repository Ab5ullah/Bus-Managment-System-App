import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';
import 'package:bus_app/features/bookings/presentation/providers/bookings_provider.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';
import 'package:bus_app/features/cancellations/presentation/providers/cancellations_provider.dart';
import 'package:bus_app/features/cancellations/presentation/widgets/cancellation_widgets.dart';

/// SCR-043: Cancel Booking — displays refund estimate via
/// `POST /api/cancellations/estimate/`, optional reason (max 250 chars), and
/// triggers D-07 confirmation calling `POST /api/cancellations/cancel-booking/`.
class CancelBookingScreen extends ConsumerStatefulWidget {
  const CancelBookingScreen({
    super.key,
    required this.pnr,
    this.initialDetail,
  });

  final String pnr;
  final BookingDetail? initialDetail;

  @override
  ConsumerState<CancelBookingScreen> createState() =>
      _CancelBookingScreenState();
}

class _CancelBookingScreenState extends ConsumerState<CancelBookingScreen> {
  final TextEditingController _reasonCtrl = TextEditingController();

  BookingDetail? _detail;
  RefundEstimate? _estimate;
  bool _isLoadingEstimate = true;
  String? _estimateError;

  String get _normalizedPnr => widget.pnr.trim().toUpperCase();

  @override
  void initState() {
    super.initState();
    _detail = widget.initialDetail;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadInitialData();
    });
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    if (_detail == null) {
      final detailRes =
          await ref.read(getBookingDetailUseCaseProvider).call(_normalizedPnr);
      if (!mounted) return;
      detailRes.when(
        success: (d) => setState(() => _detail = d),
        failure: (_) {},
      );
    }
    await _loadEstimate();
  }

  Future<void> _loadEstimate() async {
    setState(() {
      _isLoadingEstimate = true;
      _estimateError = null;
    });

    final res = await ref.read(estimateRefundUseCaseProvider).call(
          pnr: _normalizedPnr,
          seatIds: const [],
        );
    if (!mounted) return;

    res.when(
      success: (est) => setState(() {
        _estimate = est;
        _isLoadingEstimate = false;
      }),
      failure: (failure) => setState(() {
        _estimate = null;
        _isLoadingEstimate = false;
        _estimateError = failure.message.isNotEmpty
            ? ErrorMessageMapper.resolve(failure, context.l10n)
            : context.l10n.couldntCalculateRefund;
      }),
    );
  }

  Future<void> _confirmCancel() async {
    final estimate = _estimate;
    if (estimate == null || !mounted) return;
    final l10n = context.l10n;

    final result = await showConfirmCancellationDialog(
      context,
      title: l10n.dialogCancelBookingTitle,
      confirmLabel: l10n.dialogCancelBooking,
      netRefundAmount: estimate.netRefundAmount,
      currency: estimate.currency,
      onExecuteCancel: () => ref.read(cancelWholeBookingUseCaseProvider).call(
            pnr: _normalizedPnr,
            reason: _reasonCtrl.text.trim(),
          ),
    );

    if (!mounted || result == null) return;

    final refundNote = result.refundNumber.isNotEmpty
        ? ' ${l10n.refundIssuedPrefix}: ${result.refundNumber} (${CurrencyFormatter.formatPkr(result.netRefundAmount, currency: result.currency)})'
        : '';
    AppSnackbar.showSuccess(
      context,
      '${l10n.bookingCancelledSuccess}$refundNote',
    );

    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(AppRoutes.bookingDetailPath(_normalizedPnr));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final detail = _detail;

    return Scaffold(
      appBar: SafarAppBar(
        title: l10n.cancelBookingTitle,
        subtitle: _normalizedPnr,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _normalizedPnr,
                    style: AppTypography.mono(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      detail.displayRoute,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (detail.departureTimeUtc != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        DateTimeUtils.formatDateTime(
                          detail.departureTimeUtc!,
                          locale: l10n.locale.languageCode,
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: safar.mutedForeground,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          RefundEstimateCard(
            isLoading: _isLoadingEstimate,
            estimate: _estimate,
            errorMessage: _estimateError,
            onRetry: _loadEstimate,
            onViewPolicy: () => showRefundPolicySheet(context),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _reasonCtrl,
                maxLines: 3,
                maxLength: AppConstants.maxCancelReasonLength,
                decoration: InputDecoration(
                  labelText: l10n.reasonOptionalLabel,
                  hintText: l10n.reasonHint,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(context, l10n, safar),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    AppLocalizations l10n,
    SafarThemeExtension safar,
  ) {
    final canConfirm = !_isLoadingEstimate && _estimate != null;

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: safar.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PrimaryButton(
            label: l10n.cancelBookingLink,
            backgroundColor: safar.danger,
            foregroundColor: Colors.white,
            onPressed: canConfirm ? _confirmCancel : null,
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 46,
            child: OutlinedButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop(false);
                } else {
                  context.go(AppRoutes.bookingDetailPath(_normalizedPnr));
                }
              },
              child: Text(l10n.keepBookingButton),
            ),
          ),
        ],
      ),
    );
  }
}
