import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';
import 'package:bus_app/features/bookings/presentation/providers/bookings_provider.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';
import 'package:bus_app/features/cancellations/presentation/providers/cancellations_provider.dart';
import 'package:bus_app/features/cancellations/presentation/widgets/cancellation_widgets.dart';

/// SCR-044: Cancel Seats — active-seat checklist with live refund recalculation
/// (`POST /api/cancellations/estimate/`). Choosing all active seats uses the
/// full-booking cancellation endpoint cleanly per Spec Section 3.
class CancelSeatsScreen extends ConsumerStatefulWidget {
  const CancelSeatsScreen({
    super.key,
    required this.pnr,
    this.initialDetail,
  });

  final String pnr;
  final BookingDetail? initialDetail;

  @override
  ConsumerState<CancelSeatsScreen> createState() => _CancelSeatsScreenState();
}

class _CancelSeatsScreenState extends ConsumerState<CancelSeatsScreen> {
  final TextEditingController _reasonCtrl = TextEditingController();
  final Set<String> _selectedSeatIds = <String>{};

  BookingDetail? _detail;
  bool _isLoadingDetail = false;
  String? _detailError;

  RefundEstimate? _estimate;
  bool _isCalculatingEstimate = false;
  String? _estimateError;
  int _estimateGeneration = 0;

  String get _normalizedPnr => widget.pnr.trim().toUpperCase();

  @override
  void initState() {
    super.initState();
    _detail = widget.initialDetail;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _detail == null) {
        _loadDetail();
      }
    });
  }

  @override
  void dispose() {
    _estimateGeneration++;
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoadingDetail = true;
      _detailError = null;
    });
    final res =
        await ref.read(getBookingDetailUseCaseProvider).call(_normalizedPnr);
    if (!mounted) return;
    res.when(
      success: (d) => setState(() {
        _detail = d;
        _isLoadingDetail = false;
      }),
      failure: (failure) => setState(() {
        _isLoadingDetail = false;
        _detailError = ErrorMessageMapper.resolve(failure, context.l10n);
      }),
    );
  }

  void _toggleSeat(String seatId, bool selected) {
    setState(() {
      if (selected) {
        _selectedSeatIds.add(seatId);
      } else {
        _selectedSeatIds.remove(seatId);
      }
    });
    _recalculateEstimate();
  }

  Future<void> _recalculateEstimate() async {
    final generation = ++_estimateGeneration;
    if (_selectedSeatIds.isEmpty) {
      setState(() {
        _estimate = null;
        _estimateError = null;
        _isCalculatingEstimate = false;
      });
      return;
    }

    setState(() {
      _isCalculatingEstimate = true;
      _estimateError = null;
    });

    final activeCount = _detail?.activeSeats.length ?? 0;
    final selectingAll = activeCount > 0 && _selectedSeatIds.length >= activeCount;

    final res = await ref.read(estimateRefundUseCaseProvider).call(
          pnr: _normalizedPnr,
          seatIds: selectingAll
              ? const []
              : _selectedSeatIds.toList(growable: false),
        );
    if (!mounted || generation != _estimateGeneration) return;

    res.when(
      success: (est) => setState(() {
        _estimate = est;
        _isCalculatingEstimate = false;
      }),
      failure: (failure) => setState(() {
        _estimate = null;
        _isCalculatingEstimate = false;
        _estimateError = failure.message.isNotEmpty
            ? ErrorMessageMapper.resolve(failure, context.l10n)
            : context.l10n.couldntCalculateRefund;
      }),
    );
  }

  Future<void> _confirmCancelSeats() async {
    final detail = _detail;
    final estimate = _estimate;
    if (detail == null ||
        estimate == null ||
        _selectedSeatIds.isEmpty ||
        !mounted) {
      return;
    }

    final l10n = context.l10n;
    final activeSeats = detail.activeSeats;
    final cancelWholeBooking = _selectedSeatIds.length >= activeSeats.length;

    final result = await showConfirmCancellationDialog(
      context,
      title: cancelWholeBooking
          ? l10n.dialogCancelBookingTitle
          : l10n.dialogCancelSeatsTitle,
      confirmLabel: cancelWholeBooking
          ? l10n.dialogCancelBooking
          : l10n.cancelSelectedSeatsButton,
      netRefundAmount: estimate.netRefundAmount,
      currency: estimate.currency,
      onExecuteCancel: () {
        final reason = _reasonCtrl.text.trim();
        if (cancelWholeBooking) {
          return ref.read(cancelWholeBookingUseCaseProvider).call(
                pnr: _normalizedPnr,
                reason: reason,
              );
        }
        return ref.read(cancelSelectedSeatsUseCaseProvider).call(
              pnr: _normalizedPnr,
              seatIds: _selectedSeatIds.toList(growable: false),
              reason: reason,
            );
      },
    );

    if (!mounted || result == null) return;

    final refundNote = result.refundNumber.isNotEmpty
        ? ' ${l10n.refundIssuedPrefix}: ${result.refundNumber} (${CurrencyFormatter.formatPkr(result.netRefundAmount, currency: result.currency)})'
        : '';
    AppSnackbar.showSuccess(
      context,
      '${cancelWholeBooking ? l10n.bookingCancelledSuccess : l10n.seatsCancelledSuccess}$refundNote',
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
        title: l10n.cancelSeatsTitle,
        subtitle: _normalizedPnr,
      ),
      body: _isLoadingDetail && detail == null
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: SkeletonLoader(height: 240),
            )
          : detail == null
              ? ErrorView(
                  message: _detailError ?? l10n.bookingNotFound,
                  onRetry: _loadDetail,
                )
              : _buildForm(context, l10n, theme, safar, detail),
      bottomNavigationBar: detail == null
          ? null
          : _buildBottomBar(context, l10n, safar, detail),
    );
  }

  Widget _buildForm(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    SafarThemeExtension safar,
    BookingDetail detail,
  ) {
    final activeSeats = detail.activeSeats;
    final selectingAll =
        activeSeats.isNotEmpty && _selectedSeatIds.length >= activeSeats.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.bookingDetailSeatsHeading,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                ...activeSeats.map((seat) {
                  final checked = _selectedSeatIds.contains(seat.seatId);
                  return CheckboxListTile(
                    value: checked,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (v) => _toggleSeat(seat.seatId, v ?? false),
                    title: Text(
                      '${l10n.seatLabel} ${seat.seatNumber} · ${seat.passengerName}',
                      style: theme.textTheme.titleSmall,
                    ),
                    secondary: seat.fare > 0
                        ? Text(
                            CurrencyFormatter.formatPkr(
                              seat.fare,
                              currency: detail.currency,
                            ),
                            style: AppTypography.mono(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                          )
                        : null,
                  );
                }),
                if (selectingAll) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: safar.statusInfo.withValues(alpha: 0.1),
                      borderRadius: AppRadii.control,
                    ),
                    child: Text(
                      l10n.allActiveSeatsSelectedNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: safar.statusInfo,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        RefundEstimateCard(
          isLoading: _isCalculatingEstimate,
          estimate: _estimate,
          errorMessage: _estimateError,
          emptyHint: l10n.selectAtLeastOneSeat,
          onRetry: _selectedSeatIds.isEmpty ? null : _recalculateEstimate,
          onViewPolicy: () => showRefundPolicySheet(context),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _reasonCtrl,
              maxLines: 2,
              maxLength: AppConstants.maxCancelReasonLength,
              decoration: InputDecoration(
                labelText: l10n.reasonOptionalLabel,
                hintText: l10n.reasonHint,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    AppLocalizations l10n,
    SafarThemeExtension safar,
    BookingDetail detail,
  ) {
    final canSubmit = _selectedSeatIds.isNotEmpty &&
        !_isCalculatingEstimate &&
        _estimate != null;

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
            label: l10n.cancelSelectedSeatsButton,
            backgroundColor: safar.danger,
            foregroundColor: Colors.white,
            onPressed: canSubmit ? _confirmCancelSeats : null,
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
              child: Text(l10n.keepSeatsButton),
            ),
          ),
        ],
      ),
    );
  }
}
