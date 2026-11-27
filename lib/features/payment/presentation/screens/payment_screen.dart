import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/network/server_clock.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/lock_countdown_banner.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/core/widgets/status_badge.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/presentation/providers/booking_wizard_provider.dart';
import 'package:bus_app/features/payment/domain/entities/payment_entities.dart';
import 'package:bus_app/features/payment/presentation/providers/payment_provider.dart';
import 'package:bus_app/features/payment/presentation/screens/checkout_return_screen.dart';
import 'package:bus_app/features/payment/presentation/screens/stripe_checkout_webview_screen.dart';

class PaymentScreenArgs {
  const PaymentScreenArgs({this.pnr, this.booking});

  final String? pnr;
  final BookingCreated? booking;
}

/// SCR-032: Payment (Step 3 of 3) — PNR reference, trip & itemized fare
/// breakdown, Stripe-only payment method (`CD-01`), hosted Stripe initiation
/// (`SCR-033`), debug-only sandbox shortcut, and `D-06` leave/cancel dialog.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, this.args});

  final PaymentScreenArgs? args;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen>
    with WidgetsBindingObserver {
  BookingPaymentSnapshot? _snapshot;
  bool _isLoadingBooking = false;
  String? _loadError;

  bool _isInitiatingStripe = false;
  bool _isSandboxPaying = false;
  String? _actionErrorBanner;

  bool _awaitingBrowserReturn = false;
  String _activeSessionId = '';
  bool _expiredDialogOpen = false;
  bool _allowDirectPop = false;

  bool get _isBusy => _isInitiatingStripe || _isSandboxPaying;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resolveInitialBooking();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _awaitingBrowserReturn &&
        mounted) {
      _awaitingBrowserReturn = false;
      _navigateToVerification(sessionId: _activeSessionId, fromSandbox: false);
    }
  }

  void _resolveInitialBooking() {
    final directBooking =
        widget.args?.booking ?? ref.read(bookingWizardProvider).createdBooking;
    final argPnr = widget.args?.pnr?.trim() ?? '';

    if (directBooking != null &&
        (argPnr.isEmpty || argPnr == directBooking.pnr)) {
      _snapshot = BookingPaymentSnapshot.fromBookingCreated(directBooking);
      _checkTerminalStatusOnLoad(_snapshot!);
      return;
    }

    if (argPnr.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fetchBookingByPnr(argPnr);
      });
      return;
    }

    final savedCheckout = ref
        .read(paymentRepositoryProvider)
        .getPendingCheckout();
    if (savedCheckout != null && savedCheckout.pnr.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fetchBookingByPnr(savedCheckout.pnr);
      });
      return;
    }

    _loadError = 'Booking details are not available.';
  }

  Future<void> _fetchBookingByPnr(String pnr) async {
    setState(() {
      _isLoadingBooking = true;
      _loadError = null;
    });

    final res = await ref
        .read(getBookingPaymentStatusUseCaseProvider)
        .call(pnr);
    if (!mounted) return;

    res.when(
      success: (loaded) {
        setState(() {
          _isLoadingBooking = false;
          _snapshot = loaded;
        });
        _checkTerminalStatusOnLoad(loaded);
      },
      failure: (failure) {
        setState(() {
          _isLoadingBooking = false;
          _loadError = ErrorMessageMapper.resolve(failure, context.l10n);
        });
      },
    );
  }

  void _checkTerminalStatusOnLoad(BookingPaymentSnapshot snapshot) {
    final expiresAt = snapshot.expiresAtUtc;
    final remaining = expiresAt == null
        ? 1
        : ref.read(serverClockProvider).remainingSecondsUntil(expiresAt);

    if (snapshot.isConfirmed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _navigateToVerification(sessionId: '', fromSandbox: false);
        }
      });
      return;
    }

    if (snapshot.isExpired || (snapshot.isPending && remaining <= 0)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onBookingExpired();
      });
    }
  }

  Future<void> _onBookingExpired() async {
    if (_expiredDialogOpen || !mounted) return;
    _expiredDialogOpen = true;
    final l10n = context.l10n;

    await AppDialogs.showBlockingNotice(
      context,
      title: l10n.bookingExpiredTitle,
      body: l10n.errorBookingExpired,
      buttonLabel: l10n.searchAgain,
    );

    if (!mounted) return;
    await ref.read(paymentRepositoryProvider).clearPendingCheckout();
    await ref.read(bookingWizardProvider.notifier).resetAll();
    if (!mounted) return;
    _allowDirectPop = true;
    context.go(AppRoutes.home);
  }

  Future<void> _copyPnr() async {
    final pnr = _snapshot?.pnr ?? '';
    if (pnr.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: pnr));
    if (!mounted) return;
    AppSnackbar.showInfo(context, context.l10n.pnrCopied);
  }

  Future<void> _payWithStripe() async {
    final snapshot = _snapshot;
    if (snapshot == null || _isBusy) return;
    final l10n = context.l10n;

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() {
      _isInitiatingStripe = true;
      _actionErrorBanner = null;
    });

    final res = await ref
        .read(initiatePaymentUseCaseProvider)
        .call(pnr: snapshot.pnr);

    if (!mounted) return;
    setState(() => _isInitiatingStripe = false);

    await res.when(
      success: (initiation) async {
        _activeSessionId = initiation.sessionId;
        if (!initiation.hasCheckoutUrl) {
          if (initiation.status == 'CONFIRMED' ||
              initiation.status == 'SUCCESS') {
            _navigateToVerification(
              sessionId: initiation.sessionId,
              fromSandbox: false,
            );
            return;
          }
          setState(() => _actionErrorBanner = l10n.couldntOpenCheckout);
          return;
        }

        // Open hosted Stripe Checkout inside an in-app WebView (SCR-033).
        final result = await context.push<StripeCheckoutResult>(
          AppRoutes.stripeCheckout,
          extra: StripeCheckoutWebViewArgs(
            checkoutUrl: initiation.checkoutUrl,
            pnr: snapshot.pnr,
            sessionId: initiation.sessionId,
          ),
        );

        if (!mounted) return;
        if (result != null) {
          _navigateToVerification(
            sessionId: initiation.sessionId,
            fromSandbox: false,
            returnStatus: result.status,
          );
        }
      },
      failure: (failure) async {
        final code = (failure.code ?? '').toUpperCase();
        if (code == 'BOOKING_EXPIRED' || code == 'EXPIRED') {
          await _onBookingExpired();
          return;
        }
        setState(() {
          _actionErrorBanner = failure.message.isNotEmpty
              ? failure.message
              : l10n.couldntStartPayment;
        });
      },
    );
  }

  Future<void> _paySandbox() async {
    final snapshot = _snapshot;
    if (!kDebugMode || snapshot == null || _isBusy) return;
    final l10n = context.l10n;

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() {
      _isSandboxPaying = true;
      _actionErrorBanner = null;
    });

    final res = await ref
        .read(confirmMockPaymentUseCaseProvider)
        .call(pnr: snapshot.pnr, status: 'SUCCESS');

    if (!mounted) return;
    setState(() => _isSandboxPaying = false);

    res.when(
      success: (verification) {
        _navigateToVerification(
          sessionId: verification.sessionId,
          fromSandbox: true,
        );
      },
      failure: (failure) async {
        final code = (failure.code ?? '').toUpperCase();
        if (code == 'BOOKING_EXPIRED' || code == 'EXPIRED') {
          await _onBookingExpired();
          return;
        }
        setState(() {
          _actionErrorBanner = failure.message.isNotEmpty
              ? failure.message
              : l10n.couldntStartPayment;
        });
      },
    );
  }

  void _navigateToVerification({
    required String sessionId,
    required bool fromSandbox,
    String? returnStatus,
  }) {
    final snapshot = _snapshot;
    if (snapshot == null || !mounted) return;
    _allowDirectPop = true;
    context.go(
      AppRoutes.checkoutReturn,
      extra: CheckoutReturnArgs(
        pnr: snapshot.pnr,
        sessionId: sessionId.isNotEmpty ? sessionId : null,
        returnStatus: returnStatus,
        initialSnapshot: snapshot,
        fromSandbox: fromSandbox,
      ),
    );
  }

  Future<void> _showLeavePaymentDialog() async {
    final snapshot = _snapshot;
    if (snapshot == null) {
      _allowDirectPop = true;
      if (mounted) context.go(AppRoutes.home);
      return;
    }

    final result = await showDialog<_LeavePaymentAction>(
      context: context,
      builder: (ctx) => _LeavePaymentDialog(pnr: snapshot.pnr),
    );

    if (!mounted || result == null || result == _LeavePaymentAction.stay) {
      return;
    }

    if (result == _LeavePaymentAction.cancelled) {
      if (!mounted) return;
      AppSnackbar.showInfo(context, context.l10n.bookingCancelledSuccess);
    }

    await ref.read(paymentRepositoryProvider).clearPendingCheckout();
    await ref.read(bookingWizardProvider.notifier).resetAll();
    if (!mounted) return;
    _allowDirectPop = true;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final isOnline = ref.watch(isOnlineProvider);

    return PopScope(
      canPop: _allowDirectPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_allowDirectPop) {
          _showLeavePaymentDialog();
        }
      },
      child: Scaffold(
        appBar: SafarAppBar(
          title: l10n.paymentTitle,
          subtitle: l10n.step3Of3,
          onBackPressed: _showLeavePaymentDialog,
        ),
        body: _buildBody(context, l10n, theme, safar),
        bottomNavigationBar: _snapshot == null || _isLoadingBooking
            ? null
            : _buildBottomBar(context, l10n, safar, isOnline),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    SafarThemeExtension safar,
  ) {
    if (_isLoadingBooking) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            SkeletonLoader(height: 84),
            SizedBox(height: 12),
            SkeletonLoader(height: 140),
            SizedBox(height: 12),
            SkeletonLoader(height: 180),
          ],
        ),
      );
    }

    final snapshot = _snapshot;
    if (snapshot == null) {
      final pnr = widget.args?.pnr?.trim() ?? '';
      return ErrorView(
        message: _loadError ?? l10n.errorNotFound,
        onRetry: pnr.isNotEmpty ? () => _fetchBookingByPnr(pnr) : null,
      );
    }

    final expiresAt = snapshot.expiresAtUtc;

    return Column(
      children: [
        if (expiresAt != null && snapshot.isPending)
          LockCountdownBanner(
            lockedUntilUtc: expiresAt,
            label: l10n.completePaymentWithin,
            onExpired: _onBookingExpired,
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_actionErrorBanner != null) ...[
                  _ErrorBannerCard(message: _actionErrorBanner!),
                  const SizedBox(height: 12),
                ],
                if (_awaitingBrowserReturn) ...[
                  _HostedCheckoutPendingCard(
                    onVerifyNow: () {
                      _awaitingBrowserReturn = false;
                      _navigateToVerification(
                        sessionId: _activeSessionId,
                        fromSandbox: false,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                _PnrReferenceCard(
                  pnr: snapshot.pnr,
                  status: snapshot.status,
                  onCopy: _copyPnr,
                ),
                const SizedBox(height: 12),
                _TripSummaryCard(snapshot: snapshot),
                const SizedBox(height: 12),
                _FareBreakdownCard(snapshot: snapshot),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.paymentMethodHeading,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: AppRadii.control,
                            border: Border.all(
                              color: theme.colorScheme.primary,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.credit_card_rounded,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.stripeLabel,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.stripeMethodSubtitle,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: safar.mutedForeground,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.radio_button_checked_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
    bool isOnline,
  ) {
    final snapshot = _snapshot!;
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
            label:
                '${l10n.payWithStripe} · ${CurrencyFormatter.formatPkr(snapshot.netAmount, currency: snapshot.currency)}',
            isLoading: _isInitiatingStripe,
            onPressed: (!isOnline || _isBusy) ? null : _payWithStripe,
            icon: Icons.lock_outline_rounded,
          ),
          if (kDebugMode) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 42,
              child: OutlinedButton.icon(
                onPressed: (!isOnline || _isBusy) ? null : _paySandbox,
                icon: _isSandboxPaying
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.developer_mode_rounded, size: 18),
                label: Text(l10n.paySandboxDebug),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: _isBusy ? null : _showLeavePaymentDialog,
              style: TextButton.styleFrom(foregroundColor: safar.danger),
              child: Text(l10n.cancelBookingLink),
            ),
          ),
        ],
      ),
    );
  }
}

enum _LeavePaymentAction { stay, leave, cancelled }

class _LeavePaymentDialog extends ConsumerStatefulWidget {
  const _LeavePaymentDialog({required this.pnr});

  final String pnr;

  @override
  ConsumerState<_LeavePaymentDialog> createState() =>
      _LeavePaymentDialogState();
}

class _LeavePaymentDialogState extends ConsumerState<_LeavePaymentDialog> {
  bool _isCancelling = false;
  String? _errorText;

  Future<void> _confirmCancel() async {
    setState(() {
      _isCancelling = true;
      _errorText = null;
    });
    final res = await ref
        .read(cancelPendingBookingUseCaseProvider)
        .call(pnr: widget.pnr);
    if (!mounted) return;
    res.when(
      success: (_) {
        Navigator.of(context).pop(_LeavePaymentAction.cancelled);
      },
      failure: (failure) {
        setState(() {
          _isCancelling = false;
          _errorText = ErrorMessageMapper.resolve(failure, context.l10n);
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final safar = context.safarColors;

    return AlertDialog(
      title: Text(l10n.dialogLeavePaymentTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.dialogLeavePaymentBody),
          if (_errorText != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorText!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: safar.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isCancelling
              ? null
              : () => Navigator.of(context).pop(_LeavePaymentAction.stay),
          child: Text(l10n.dialogStay),
        ),
        TextButton(
          onPressed: _isCancelling
              ? null
              : () => Navigator.of(context).pop(_LeavePaymentAction.leave),
          child: Text(l10n.dialogLeave),
        ),
        TextButton(
          onPressed: _isCancelling ? null : _confirmCancel,
          style: TextButton.styleFrom(foregroundColor: safar.danger),
          child: _isCancelling
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.dialogCancelBooking),
        ),
      ],
    );
  }
}

class _PnrReferenceCard extends StatelessWidget {
  const _PnrReferenceCard({
    required this.pnr,
    required this.status,
    required this.onCopy,
  });

  final String pnr;
  final String status;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.bookingReferenceLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: safar.secondarySurface,
                          borderRadius: AppRadii.control,
                          border: Border.all(color: safar.border),
                        ),
                        child: Text(
                          pnr,
                          style: AppTypography.mono(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: onCopy,
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        tooltip: l10n.copyPnrTooltip,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            StatusBadge(status: status),
          ],
        ),
      ),
    );
  }
}

class _TripSummaryCard extends StatelessWidget {
  const _TripSummaryCard({required this.snapshot});

  final BookingPaymentSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final l10n = context.l10n;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (snapshot.routeLabel.isNotEmpty)
              Text(snapshot.routeLabel, style: theme.textTheme.titleMedium),
            if (snapshot.originTerminal.isNotEmpty ||
                snapshot.destinationTerminal.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '${snapshot.originTerminal} → ${snapshot.destinationTerminal}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: safar.mutedForeground,
                ),
              ),
            ],
            if (snapshot.departureTimeUtc != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 15,
                    color: safar.mutedForeground,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    DateTimeUtils.formatDateTime(
                      snapshot.departureTimeUtc!,
                      locale: l10n.locale.languageCode,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                ],
              ),
            ],
            if (snapshot.seatNumbers.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: snapshot.seatNumbers
                    .map(
                      (s) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: safar.secondarySurface,
                          borderRadius: AppRadii.control,
                          border: Border.all(color: safar.border),
                        ),
                        child: Text(
                          '${l10n.seatLabel} $s',
                          style: AppTypography.mono(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FareBreakdownCard extends StatelessWidget {
  const _FareBreakdownCard({required this.snapshot});

  final BookingPaymentSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final currency = snapshot.currency;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.fareSummaryHeading, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            _AmountRow(
              label: l10n.fareLabel,
              value: CurrencyFormatter.formatPkr(
                snapshot.totalGrossFare,
                currency: currency,
              ),
            ),
            if (snapshot.discountAmount > 0) ...[
              const SizedBox(height: 8),
              _AmountRow(
                label: l10n.discountLabel,
                value:
                    '-${CurrencyFormatter.formatPkr(snapshot.discountAmount, currency: currency)}',
                valueColor: safar.statusSuccess,
              ),
            ],
            const SizedBox(height: 8),
            _AmountRow(
              label: l10n.taxLabel,
              value: CurrencyFormatter.formatPkr(
                snapshot.taxAmount,
                currency: currency,
              ),
            ),
            const SizedBox(height: 8),
            _AmountRow(
              label: l10n.serviceFeeLabel,
              value: CurrencyFormatter.formatPkr(
                snapshot.serviceFee,
                currency: currency,
              ),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: safar.border),
            const SizedBox(height: 12),
            _AmountRow(
              label: l10n.totalLabel,
              value: CurrencyFormatter.formatPkr(
                snapshot.netAmount,
                currency: currency,
              ),
              isTotal: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isTotal = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: isTotal
              ? theme.textTheme.titleMedium
              : theme.textTheme.bodyMedium?.copyWith(
                  color: safar.mutedForeground,
                ),
        ),
        Text(
          value,
          style: AppTypography.mono(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
            color: valueColor ?? theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _ErrorBannerCard extends StatelessWidget {
  const _ErrorBannerCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final safar = context.safarColors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: safar.danger.withValues(alpha: 0.1),
        borderRadius: AppRadii.control,
        border: Border.all(color: safar.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: safar.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: safar.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HostedCheckoutPendingCard extends StatelessWidget {
  const _HostedCheckoutPendingCard({required this.onVerifyNow});

  final VoidCallback onVerifyNow;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Card(
      color: safar.statusInfo.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.paymentBrowserOpenedTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                color: safar.statusInfo,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.paymentBrowserOpenedBody,
              style: theme.textTheme.bodySmall?.copyWith(
                color: safar.mutedForeground,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: onVerifyNow,
              child: Text(l10n.checkPaymentStatus),
            ),
          ],
        ),
      ),
    );
  }
}
