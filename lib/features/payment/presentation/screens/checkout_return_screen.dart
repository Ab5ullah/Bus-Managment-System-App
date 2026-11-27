import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/booking_wizard/presentation/providers/booking_wizard_provider.dart';
import 'package:bus_app/features/payment/domain/entities/payment_entities.dart';
import 'package:bus_app/features/payment/presentation/providers/payment_provider.dart';
import 'package:bus_app/features/payment/presentation/screens/payment_screen.dart';
import 'package:bus_app/features/tickets/domain/entities/ticket.dart';
import 'package:bus_app/features/tickets/presentation/providers/tickets_provider.dart';
import 'package:bus_app/features/tickets/presentation/widgets/ticket_qr_card.dart';

enum CheckoutReturnPhase {
  verifying,
  confirmed,
  failedCancelled,
  stillPendingTimeout,
  expired,
}

class CheckoutReturnArgs {
  const CheckoutReturnArgs({
    this.pnr,
    this.sessionId,
    this.returnStatus,
    this.initialSnapshot,
    this.fromSandbox = false,
  });

  final String? pnr;
  final String? sessionId;
  final String? returnStatus;
  final BookingPaymentSnapshot? initialSnapshot;
  final bool fromSandbox;
}

/// SCR-034: Checkout Return / Booking Confirmation screen.
/// Verifies Stripe session (`POST /api/payments/verify-stripe-session/`),
/// polls `GET /api/bookings/{pnr}/` every 2s up to 60s until terminal state,
/// and displays QR boarding passes + receipt + PDF export on confirmation.
class CheckoutReturnScreen extends ConsumerStatefulWidget {
  const CheckoutReturnScreen({super.key, required this.args});

  final CheckoutReturnArgs args;

  @override
  ConsumerState<CheckoutReturnScreen> createState() =>
      _CheckoutReturnScreenState();
}

class _CheckoutReturnScreenState extends ConsumerState<CheckoutReturnScreen> {
  CheckoutReturnPhase _phase = CheckoutReturnPhase.verifying;
  String _effectivePnr = '';
  BookingPaymentSnapshot? _booking;
  List<Ticket> _tickets = const [];
  PaymentReceipt? _receipt;
  bool _confirmedNotCharged = false;
  bool _receiptExpanded = true;
  bool _isCancelling = false;
  String? _downloadingTicketNo;
  String? _ticketsError;
  int _runGeneration = 0;

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _receiptCardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _booking = widget.args.initialSnapshot;
    _effectivePnr = (widget.args.pnr ?? _booking?.pnr ?? '').trim();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startVerification();
    });
  }

  @override
  void dispose() {
    _runGeneration++;
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _startVerification() async {
    final generation = ++_runGeneration;
    final paymentRepo = ref.read(paymentRepositoryProvider);
    final pendingSaved = paymentRepo.getPendingCheckout();

    var pnr = (widget.args.pnr ?? '').trim();
    if (pnr.isEmpty) {
      pnr = (pendingSaved?.pnr ?? '').trim();
    }
    if (pnr.isEmpty) {
      pnr = (ref.read(bookingWizardProvider).createdBooking?.pnr ?? '').trim();
    }

    var sessionId = (widget.args.sessionId ?? '').trim();
    if (sessionId.isEmpty) {
      sessionId = (pendingSaved?.sessionId ?? '').trim();
    }

    setState(() {
      _phase = CheckoutReturnPhase.verifying;
      _effectivePnr = pnr;
      _confirmedNotCharged = false;
      _ticketsError = null;
    });

    if (pnr.isEmpty && sessionId.isEmpty) {
      setState(() => _phase = CheckoutReturnPhase.failedCancelled);
      return;
    }

    String? knownReceiptNo;
    var verifiedUnpaid = false;
    final isCancelRedirect =
        (widget.args.returnStatus ?? '').trim().toLowerCase() == 'cancel';

    // Step 1: Verify Stripe Checkout session if sessionId is present.
    if (sessionId.isNotEmpty) {
      final verifyRes = await ref
          .read(verifyStripeSessionUseCaseProvider)
          .call(sessionId: sessionId, pnr: pnr.isEmpty ? null : pnr);
      if (!mounted || generation != _runGeneration) return;

      verifyRes.when(
        success: (verification) {
          if (verification.pnr.isNotEmpty) {
            pnr = verification.pnr;
            _effectivePnr = pnr;
          }
          if (verification.receiptNumber.isNotEmpty) {
            knownReceiptNo = verification.receiptNumber;
          }
          if (verification.isExplicitlyUnpaidOrFailed) {
            verifiedUnpaid = true;
          }
        },
        failure: (_) {
          // Continue to booking polling so transient errors don't hide success.
        },
      );
    }

    if (pnr.isEmpty) {
      setState(() {
        _phase = CheckoutReturnPhase.failedCancelled;
        _confirmedNotCharged = verifiedUnpaid;
      });
      return;
    }

    // If explicitly returned via cancel_url or verified unpaid, check booking
    // status once rather than blocking the user for 60s.
    if (isCancelRedirect || (verifiedUnpaid && !widget.args.fromSandbox)) {
      final singleCheck = await ref
          .read(getBookingPaymentStatusUseCaseProvider)
          .call(pnr);
      if (!mounted || generation != _runGeneration) return;

      var handled = false;
      singleCheck.when(
        success: (snapshot) async {
          _booking = snapshot;
          if (snapshot.isConfirmed) {
            handled = true;
            await _loadConfirmedDetails(
              pnr: pnr,
              snapshot: snapshot,
              knownReceiptNumber: knownReceiptNo,
              generation: generation,
            );
          } else if (snapshot.isExpired) {
            handled = true;
            await _finishWithPhase(CheckoutReturnPhase.expired);
          } else {
            handled = true;
            setState(() {
              _phase = CheckoutReturnPhase.failedCancelled;
              _confirmedNotCharged =
                  verifiedUnpaid || snapshot.isFailed || snapshot.isCancelled;
            });
          }
        },
        failure: (_) {
          if (verifiedUnpaid || isCancelRedirect) {
            handled = true;
            setState(() {
              _phase = CheckoutReturnPhase.failedCancelled;
              _confirmedNotCharged = verifiedUnpaid;
            });
          }
        },
      );
      if (handled) return;
    }

    // Step 2: Poll GET /api/bookings/{pnr}/ with progressive backoff up to timeout.
    final pollInterval = ref.read(paymentPollIntervalProvider);
    final pollTimeout = ref.read(paymentPollTimeoutProvider);
    final timeoutMs = pollTimeout.inMilliseconds;
    final deadline = DateTime.now().add(pollTimeout);
    var elapsedMs = 0;
    var attempt = 0;

    while (mounted && generation == _runGeneration) {
      final res = await ref
          .read(getBookingPaymentStatusUseCaseProvider)
          .call(pnr);
      if (!mounted || generation != _runGeneration) return;

      BookingPaymentSnapshot? latestSnapshot;
      Failure? pollFailure;
      res.when(
        success: (snapshot) => latestSnapshot = snapshot,
        failure: (failure) => pollFailure = failure,
      );

      if (pollFailure != null &&
          (pollFailure!.statusCode == 401 ||
              pollFailure!.statusCode == 403 ||
              pollFailure!.statusCode == 404)) {
        setState(() => _phase = CheckoutReturnPhase.failedCancelled);
        return;
      }

      if (latestSnapshot != null) {
        _booking = latestSnapshot;
        if (latestSnapshot!.isConfirmed) {
          await _loadConfirmedDetails(
            pnr: pnr,
            snapshot: latestSnapshot!,
            knownReceiptNumber: knownReceiptNo,
            generation: generation,
          );
          return;
        }
        if (latestSnapshot!.isExpired) {
          await _finishWithPhase(CheckoutReturnPhase.expired);
          return;
        }
        if (latestSnapshot!.isFailed || latestSnapshot!.isCancelled) {
          setState(() {
            _phase = CheckoutReturnPhase.failedCancelled;
            _confirmedNotCharged = true;
          });
          return;
        }
      }

      final now = DateTime.now();
      if (elapsedMs >= timeoutMs || !now.isBefore(deadline)) {
        setState(() => _phase = CheckoutReturnPhase.stillPendingTimeout);
        return;
      }

      // Progressive backoff: 1x, 1.5x, 2.5x, 4x, 5x (capped at 10s for real runs).
      const multipliers = [1.0, 1.5, 2.5, 4.0, 5.0];
      final mult =
          multipliers[attempt < multipliers.length
              ? attempt
              : multipliers.length - 1];
      attempt++;
      var nextDelayMs = (pollInterval.inMilliseconds * mult).round();
      if (pollInterval.inSeconds >= 1 && nextDelayMs > 10000) {
        nextDelayMs = 10000;
      }
      final remainingByVirtual = timeoutMs - elapsedMs;
      final remainingByWall = deadline.difference(now).inMilliseconds;
      final remainingMs = remainingByVirtual < remainingByWall
          ? remainingByVirtual
          : remainingByWall;
      final waitMs = nextDelayMs < remainingMs ? nextDelayMs : remainingMs;
      if (waitMs > 0) {
        await Future<void>.delayed(Duration(milliseconds: waitMs));
        elapsedMs += waitMs;
      } else {
        setState(() => _phase = CheckoutReturnPhase.stillPendingTimeout);
        return;
      }
    }
  }

  Future<void> _loadConfirmedDetails({
    required String pnr,
    required BookingPaymentSnapshot snapshot,
    required String? knownReceiptNumber,
    required int generation,
  }) async {
    final ticketsFuture = ref
        .read(getTicketsByBookingUseCaseProvider)
        .call(pnr);
    final paymentsFuture = ref
        .read(getPaymentsByBookingUseCaseProvider)
        .call(pnr);

    final ticketsRes = await ticketsFuture;
    final paymentsRes = await paymentsFuture;
    if (!mounted || generation != _runGeneration) return;

    var loadedTickets = const <Ticket>[];
    String? ticketsErr;
    ticketsRes.when(
      success: (list) => loadedTickets = list,
      failure: (failure) {
        ticketsErr = ErrorMessageMapper.resolve(failure, context.l10n);
      },
    );

    var receiptNo = snapshot.receiptNumber.isNotEmpty
        ? snapshot.receiptNumber
        : (knownReceiptNumber ?? '');
    if (receiptNo.isEmpty) {
      paymentsRes.when(
        success: (records) {
          for (final r in records) {
            if (r.receiptNumber.isNotEmpty) {
              receiptNo = r.receiptNumber;
              break;
            }
          }
        },
        failure: (_) {},
      );
    }

    PaymentReceipt? loadedReceipt;
    if (receiptNo.isNotEmpty) {
      final receiptRes = await ref
          .read(getPaymentReceiptUseCaseProvider)
          .call(receiptNo);
      if (!mounted || generation != _runGeneration) return;
      receiptRes.when(
        success: (r) => loadedReceipt = r,
        failure: (_) {
          // Spec line 1181: if receipt endpoint fails, hide receipt block cleanly.
        },
      );
    }

    await ref.read(paymentRepositoryProvider).clearPendingCheckout();
    if (!mounted || generation != _runGeneration) return;

    setState(() {
      _booking = snapshot;
      _tickets = loadedTickets;
      _ticketsError = ticketsErr;
      _receipt = loadedReceipt;
      _phase = CheckoutReturnPhase.confirmed;
    });
  }

  Future<void> _finishWithPhase(CheckoutReturnPhase phase) async {
    await ref.read(paymentRepositoryProvider).clearPendingCheckout();
    if (!mounted) return;
    setState(() => _phase = phase);
  }

  Future<void> _reloadTicketsOnly() async {
    if (_effectivePnr.isEmpty) return;
    setState(() => _ticketsError = null);
    final res = await ref
        .read(getTicketsByBookingUseCaseProvider)
        .call(_effectivePnr);
    if (!mounted) return;
    res.when(
      success: (list) => setState(() => _tickets = list),
      failure: (failure) => setState(
        () => _ticketsError = ErrorMessageMapper.resolve(failure, context.l10n),
      ),
    );
  }

  Future<void> _downloadPdf(String ticketNumber) async {
    if (_downloadingTicketNo != null) return;
    final l10n = context.l10n;
    setState(() => _downloadingTicketNo = ticketNumber);

    final res = await ref
        .read(pdfPassExporterProvider)
        .exportAndShare(ticketNumber);

    if (!mounted) return;
    setState(() => _downloadingTicketNo = null);

    res.when(
      success: (_) {},
      failure: (_) {
        AppSnackbar.showError(context, l10n.pdfDownloadFailed);
      },
    );
  }

  Future<void> _copyPnr() async {
    if (_effectivePnr.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _effectivePnr));
    if (!mounted) return;
    AppSnackbar.showInfo(context, context.l10n.pnrCopied);
  }

  Future<void> _goHomeClearingWizard() async {
    await ref.read(paymentRepositoryProvider).clearPendingCheckout();
    await ref.read(bookingWizardProvider.notifier).resetAll();
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  Future<void> _goToBookingDetail() async {
    final pnr = _effectivePnr;
    await ref.read(bookingWizardProvider.notifier).resetAll();
    if (!mounted) return;
    if (pnr.isNotEmpty) {
      context.go(AppRoutes.bookingDetailPath(pnr));
    } else {
      context.go(AppRoutes.myBookings);
    }
  }

  Future<void> _cancelPendingBooking() async {
    if (_effectivePnr.isEmpty || _isCancelling) return;
    final l10n = context.l10n;
    final confirmed = await AppDialogs.showConfirmation(
      context,
      title: l10n.dialogCancelBookingTitle,
      body: l10n.cancelBookingConfirmBody,
      confirmLabel: l10n.dialogCancelBooking,
      cancelLabel: l10n.dialogKeep,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isCancelling = true);
    final res = await ref
        .read(cancelPendingBookingUseCaseProvider)
        .call(pnr: _effectivePnr);
    if (!mounted) return;
    setState(() => _isCancelling = false);

    res.when(
      success: (_) async {
        AppSnackbar.showInfo(context, l10n.bookingCancelledSuccess);
        await _goHomeClearingWizard();
      },
      failure: (failure) {
        AppSnackbar.showError(
          context,
          ErrorMessageMapper.resolve(failure, l10n),
        );
      },
    );
  }

  void _focusReceipt() {
    setState(() => _receiptExpanded = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _receiptCardKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showBackButton = _phase != CheckoutReturnPhase.verifying;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_phase == CheckoutReturnPhase.confirmed ||
            _phase == CheckoutReturnPhase.expired) {
          _goHomeClearingWizard();
        } else if (_phase != CheckoutReturnPhase.verifying) {
          if (context.canPop()) {
            context.pop();
          } else {
            _goHomeClearingWizard();
          }
        }
      },
      child: Scaffold(
        appBar: SafarAppBar(
          title: _phase == CheckoutReturnPhase.confirmed
              ? l10n.boardingPassesHeading
              : l10n.paymentTitle,
          showBack: showBackButton,
          onBackPressed: () {
            if (_phase == CheckoutReturnPhase.confirmed ||
                _phase == CheckoutReturnPhase.expired) {
              _goHomeClearingWizard();
            } else if (context.canPop()) {
              context.pop();
            } else {
              _goHomeClearingWizard();
            }
          },
        ),
        body: switch (_phase) {
          CheckoutReturnPhase.verifying => _buildVerifyingState(context, l10n),
          CheckoutReturnPhase.confirmed => _buildConfirmedState(context, l10n),
          CheckoutReturnPhase.failedCancelled => _buildFailedState(
            context,
            l10n,
          ),
          CheckoutReturnPhase.stillPendingTimeout => _buildPendingTimeoutState(
            context,
            l10n,
          ),
          CheckoutReturnPhase.expired => _buildExpiredState(context, l10n),
        },
        bottomNavigationBar: _phase == CheckoutReturnPhase.confirmed
            ? _buildConfirmedBottomBar(context, l10n)
            : null,
      ),
    );
  }

  Widget _buildVerifyingState(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(strokeWidth: 3.2),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.confirmingPaymentTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.confirmingPaymentBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: safar.mutedForeground,
                ),
              ),
              if (_effectivePnr.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  _effectivePnr,
                  style: AppTypography.mono(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: safar.mutedForeground,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmedState(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final booking = _booking;

    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: safar.statusSuccess.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: safar.statusSuccess,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.bookingConfirmedTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.bookingConfirmedSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                  if (_effectivePnr.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsetsDirectional.only(
                        start: 12,
                        end: 4,
                        top: 2,
                        bottom: 2,
                      ),
                      decoration: BoxDecoration(
                        color: safar.secondarySurface,
                        borderRadius: AppRadii.control,
                        border: Border.all(color: safar.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _effectivePnr,
                            style: AppTypography.mono(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          IconButton(
                            onPressed: _copyPnr,
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            tooltip: l10n.copyPnrTooltip,
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (booking != null &&
                      (booking.routeLabel.isNotEmpty ||
                          booking.departureTimeUtc != null)) ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, color: safar.border),
                    const SizedBox(height: 12),
                    if (booking.routeLabel.isNotEmpty)
                      Text(
                        booking.routeLabel,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall,
                      ),
                    if (booking.departureTimeUtc != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        DateTimeUtils.formatDateTime(
                          booking.departureTimeUtc!,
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
          const SizedBox(height: 20),
          Text(l10n.boardingPassesHeading, style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          if (_ticketsError != null && _tickets.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      _ticketsError!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _reloadTicketsOnly,
                      child: Text(l10n.tryAgain),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._tickets.map(
              (ticket) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TicketQrCard(
                  ticket: ticket,
                  routeFallback: booking?.routeLabel ?? '',
                  isDownloadingPdf: _downloadingTicketNo == ticket.ticketNumber,
                  onDownloadPdf: () => _downloadPdf(ticket.ticketNumber),
                ),
              ),
            ),
          if (_receipt != null) ...[
            const SizedBox(height: 8),
            _ReceiptBlockCard(
              key: _receiptCardKey,
              receipt: _receipt!,
              expanded: _receiptExpanded,
              onToggleExpanded: () =>
                  setState(() => _receiptExpanded = !_receiptExpanded),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConfirmedBottomBar(BuildContext context, AppLocalizations l10n) {
    final safar = context.safarColors;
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
            label: l10n.doneButton,
            onPressed: _goHomeClearingWizard,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (_receipt != null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _focusReceipt,
                    child: Text(l10n.viewReceipt),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: OutlinedButton(
                  onPressed: _goToBookingDetail,
                  child: Text(l10n.viewBooking),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFailedState(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: safar.danger.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cancel_outlined,
                  size: 40,
                  color: safar.danger,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.paymentNotCompletedTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                _confirmedNotCharged
                    ? l10n.notChargedBody
                    : l10n.paymentRetryHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: safar.mutedForeground,
                ),
              ),
              const SizedBox(height: 24),
              if (_effectivePnr.isNotEmpty)
                PrimaryButton(
                  label: l10n.tryAgain,
                  onPressed: () {
                    context.go(
                      AppRoutes.payment,
                      extra: PaymentScreenArgs(
                        pnr: _effectivePnr,
                        booking: ref.read(bookingWizardProvider).createdBooking,
                      ),
                    );
                  },
                ),
              if (_effectivePnr.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton(
                    onPressed: _isCancelling ? null : _cancelPendingBooking,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: safar.danger,
                      side: BorderSide(color: safar.danger),
                    ),
                    child: _isCancelling
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.cancelBookingLink),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPendingTimeoutState(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: safar.statusWarning.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.hourglass_top_rounded,
                  size: 40,
                  color: safar.statusWarning,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.paymentStillConfirmingTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.paymentStillConfirmingBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: safar.mutedForeground,
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: l10n.checkAgain,
                onPressed: _startVerification,
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: _goToBookingDetail,
                  child: Text(l10n.viewMyBooking),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpiredState(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: safar.danger.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.timer_off_outlined,
                  size: 40,
                  color: safar.danger,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.bookingExpiredTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.errorBookingExpired,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: safar.mutedForeground,
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: l10n.searchAgain,
                onPressed: _goHomeClearingWizard,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptBlockCard extends StatelessWidget {
  const _ReceiptBlockCard({
    super.key,
    required this.receipt,
    required this.expanded,
    required this.onToggleExpanded,
  });

  final PaymentReceipt receipt;
  final bool expanded;
  final VoidCallback onToggleExpanded;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final currency = receipt.currency;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onToggleExpanded,
              borderRadius: AppRadii.control,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.receiptHeading,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${l10n.receiptNumberLabel}: ${receipt.receiptNumber}',
                          style: AppTypography.mono(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: safar.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: safar.mutedForeground,
                  ),
                ],
              ),
            ),
            if (expanded) ...[
              const SizedBox(height: 12),
              Divider(height: 1, color: safar.border),
              const SizedBox(height: 12),
              _ReceiptLine(
                label: l10n.fareLabel,
                value: CurrencyFormatter.formatPkr(
                  receipt.grossFare,
                  currency: currency,
                ),
              ),
              if (receipt.discountAmount > 0) ...[
                const SizedBox(height: 6),
                _ReceiptLine(
                  label: l10n.discountLabel,
                  value:
                      '-${CurrencyFormatter.formatPkr(receipt.discountAmount, currency: currency)}',
                  valueColor: safar.statusSuccess,
                ),
              ],
              const SizedBox(height: 6),
              _ReceiptLine(
                label: l10n.taxLabel,
                value: CurrencyFormatter.formatPkr(
                  receipt.taxAmount,
                  currency: currency,
                ),
              ),
              const SizedBox(height: 6),
              _ReceiptLine(
                label: l10n.serviceFeeLabel,
                value: CurrencyFormatter.formatPkr(
                  receipt.serviceFee,
                  currency: currency,
                ),
              ),
              if (receipt.paidAtUtc != null) ...[
                const SizedBox(height: 6),
                _ReceiptLine(
                  label: l10n.paidAtLabel,
                  value: DateTimeUtils.formatDateTime(
                    receipt.paidAtUtc!,
                    locale: l10n.locale.languageCode,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Divider(height: 1, color: safar.border),
              const SizedBox(height: 10),
              _ReceiptLine(
                label: l10n.totalPaidLabel,
                value: CurrencyFormatter.formatPkr(
                  receipt.totalPaid,
                  currency: currency,
                ),
                isTotal: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({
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
              ? theme.textTheme.titleSmall
              : theme.textTheme.bodyMedium?.copyWith(
                  color: safar.mutedForeground,
                ),
        ),
        Text(
          value,
          style: AppTypography.mono(
            fontSize: isTotal ? 15 : 13,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
            color: valueColor ?? theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
