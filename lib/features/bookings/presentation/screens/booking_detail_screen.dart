import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/server_clock.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/cnic_masker.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/core/widgets/status_badge.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';
import 'package:bus_app/features/bookings/presentation/providers/bookings_provider.dart';
import 'package:bus_app/features/payment/presentation/screens/payment_screen.dart';
import 'package:bus_app/features/tickets/presentation/providers/tickets_provider.dart';

/// SCR-041: Booking Detail — displays full trip info, seat statuses, fare
/// breakdown, payment & refund summaries, offline cache fallback, and dynamic
/// status-driven actions.
class BookingDetailScreen extends ConsumerStatefulWidget {
  const BookingDetailScreen({
    super.key,
    required this.pnr,
    this.initialDetail,
  });

  final String pnr;
  final BookingDetail? initialDetail;

  @override
  ConsumerState<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  BookingDetail? _detail;
  bool _isLoading = false;
  bool _isShowingCached = false;
  bool _isExportingPdf = false;
  String? _errorMessage;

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

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = _detail == null;
      _errorMessage = null;
      _isShowingCached = false;
    });

    final res =
        await ref.read(getBookingDetailUseCaseProvider).call(_normalizedPnr);
    if (!mounted) return;

    await res.when(
      success: (loaded) async {
        setState(() {
          _detail = loaded;
          _isLoading = false;
          _isShowingCached = false;
          _errorMessage = null;
        });
      },
      failure: (failure) async {
        final isOfflineErr =
            failure is NetworkFailure || failure is TimeoutFailure;
        if (isOfflineErr) {
          final cached = await ref
              .read(getCachedBookingDetailUseCaseProvider)
              .call(_normalizedPnr);
          if (!mounted) return;
          if (cached != null) {
            setState(() {
              _detail = cached;
              _isLoading = false;
              _isShowingCached = true;
              _errorMessage = null;
            });
            return;
          }
        }
        final code = (failure.code ?? '').toUpperCase();
        final isNotFound = failure.statusCode == 404 ||
            failure.statusCode == 403 ||
            failure is PermissionFailure ||
            code == 'NOT_FOUND';
        setState(() {
          _isLoading = false;
          _errorMessage = isNotFound
              ? context.l10n.bookingNotFound
              : ErrorMessageMapper.resolve(failure, context.l10n);
        });
      },
    );
  }

  Future<void> _copyPnr() async {
    await Clipboard.setData(ClipboardData(text: _normalizedPnr));
    if (!mounted) return;
    AppSnackbar.showInfo(context, context.l10n.pnrCopied);
  }

  Future<void> _downloadPdfPass(BookingDetail detail) async {
    if (_isExportingPdf) return;
    final l10n = context.l10n;

    final knownTicketNumbers = detail.activeSeats
        .map((s) => s.ticketNumber.trim())
        .where((t) => t.isNotEmpty)
        .toList(growable: false);

    setState(() => _isExportingPdf = true);

    String? ticketToDownload;
    if (knownTicketNumbers.length == 1) {
      ticketToDownload = knownTicketNumbers.first;
    } else {
      final ticketsRes = await ref
          .read(getTicketsByBookingUseCaseProvider)
          .call(detail.pnr);
      if (!mounted) return;

      final activeTickets = ticketsRes.dataOrNull
              ?.where((t) => !t.isCancelled && t.ticketNumber.isNotEmpty)
              .toList(growable: false) ??
          const [];

      if (activeTickets.isEmpty) {
        setState(() => _isExportingPdf = false);
        AppSnackbar.showError(context, l10n.noTicketsIssuedYet);
        return;
      } else if (activeTickets.length == 1) {
        ticketToDownload = activeTickets.first.ticketNumber;
      } else {
        setState(() => _isExportingPdf = false);
        ticketToDownload = await showModalBottomSheet<String>(
          context: context,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    l10n.selectTicketForPdf,
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                ...activeTickets.map(
                  (t) => ListTile(
                    leading: const Icon(Icons.picture_as_pdf_outlined),
                    title: Text('${l10n.seatLabel} ${t.seatNumber} · ${t.passengerName}'),
                    subtitle: Text(
                      t.ticketNumber,
                      style: AppTypography.mono(fontSize: 12),
                    ),
                    onTap: () => Navigator.of(ctx).pop(t.ticketNumber),
                  ),
                ),
              ],
            ),
          ),
        );
        if (!mounted || ticketToDownload == null) return;
        setState(() => _isExportingPdf = true);
      }
    }

    final exportRes = await ref
        .read(pdfPassExporterProvider)
        .exportAndShare(ticketToDownload);
    if (!mounted) return;
    setState(() => _isExportingPdf = false);

    exportRes.when(
      success: (_) {},
      failure: (_) => AppSnackbar.showError(context, l10n.pdfDownloadFailed),
    );
  }

  Future<void> _openAndRefreshOnReturn(Future<Object?> navigation) async {
    final l10n = context.l10n;
    final result = await navigation;
    if (!mounted) return;
    if (result == true) {
      await _loadDetail();
      if (!mounted) return;
      await ref.read(myBookingsProvider.notifier).refresh(l10n: l10n);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final detail = _detail;

    return Scaffold(
      appBar: SafarAppBar(
        title: _normalizedPnr,
        actions: [
          IconButton(
            onPressed: _copyPnr,
            icon: const Icon(Icons.copy_rounded),
            tooltip: l10n.copyPnrTooltip,
          ),
        ],
      ),
      body: _buildBody(context, l10n, detail),
      bottomNavigationBar: detail == null || _isLoading
          ? null
          : _buildActionBar(context, l10n, detail),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    BookingDetail? detail,
  ) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    if (_isLoading && detail == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            SkeletonLoader(height: 96),
            SizedBox(height: 12),
            SkeletonLoader(height: 160),
            SizedBox(height: 12),
            SkeletonLoader(height: 180),
          ],
        ),
      );
    }

    if (detail == null) {
      return ErrorView(
        message: _errorMessage ?? l10n.bookingNotFound,
        onRetry: _errorMessage == l10n.bookingNotFound ? null : _loadDetail,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDetail,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          if (_isShowingCached) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: safar.secondarySurface,
                borderRadius: AppRadii.control,
                border: Border.all(color: safar.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.offline_pin_outlined,
                    size: 16,
                    color: safar.mutedForeground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.showingOfflineCached,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: safar.mutedForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          // Status & Booked-on Header Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detail.displayRoute,
                          style: theme.textTheme.titleLarge,
                        ),
                        if (detail.createdAtUtc != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${l10n.bookedOnLabel}: ${DateTimeUtils.formatDateTime(detail.createdAtUtc!, locale: l10n.locale.languageCode)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: safar.mutedForeground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  StatusBadge(status: detail.status),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Trip Block
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.bookingDetailTripHeading,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  if (detail.originTerminal.isNotEmpty ||
                      detail.destinationTerminal.isNotEmpty)
                    _DetailRow(
                      label: '${l10n.fromLabel} → ${l10n.toLabel}',
                      value:
                          '${detail.originTerminal.isNotEmpty ? detail.originTerminal : detail.originCity} → ${detail.destinationTerminal.isNotEmpty ? detail.destinationTerminal : detail.destinationCity}',
                    ),
                  if (detail.departureTimeUtc != null)
                    _DetailRow(
                      label: l10n.departureChip,
                      value: DateTimeUtils.formatDateTime(
                        detail.departureTimeUtc!,
                        locale: l10n.locale.languageCode,
                      ),
                    ),
                  if (detail.busType.isNotEmpty)
                    _DetailRow(
                      label: l10n.coachClassLabel,
                      value: l10n.busClassDisplay(detail.busType),
                    ),
                  if (detail.busRegistration.isNotEmpty)
                    _DetailRow(
                      label: l10n.busRegLabel,
                      value: detail.busRegistration,
                      isMono: true,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Seats & Passengers Block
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
                  ...detail.seats.map(
                    (seat) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: safar.secondarySurface,
                          borderRadius: AppRadii.control,
                          border: Border.all(color: safar.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: AppRadii.control,
                                border: Border.all(color: safar.border),
                              ),
                              child: Text(
                                seat.seatNumber,
                                style: AppTypography.mono(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    seat.passengerName,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  if (seat.passengerGender.isNotEmpty ||
                                      seat.cnicOrId.isNotEmpty)
                                    Text(
                                      [
                                        if (seat.passengerGender.isNotEmpty)
                                          seat.passengerGender,
                                        if (seat.cnicOrId.isNotEmpty)
                                          CnicMasker.mask(seat.cnicOrId),
                                      ].join(' · '),
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: safar.mutedForeground,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(status: seat.status),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Fare & Payment Block
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.fareSummaryHeading,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  _MoneyRow(
                    label: l10n.fareLabel,
                    value: CurrencyFormatter.formatPkr(
                      detail.totalGrossFare,
                      currency: detail.currency,
                    ),
                  ),
                  if (detail.discountAmount > 0)
                    _MoneyRow(
                      label: l10n.discountLabel,
                      value:
                          '-${CurrencyFormatter.formatPkr(detail.discountAmount, currency: detail.currency)}',
                      valueColor: safar.statusSuccess,
                    ),
                  _MoneyRow(
                    label: l10n.taxLabel,
                    value: CurrencyFormatter.formatPkr(
                      detail.taxAmount,
                      currency: detail.currency,
                    ),
                  ),
                  _MoneyRow(
                    label: l10n.serviceFeeLabel,
                    value: CurrencyFormatter.formatPkr(
                      detail.serviceFee,
                      currency: detail.currency,
                    ),
                  ),
                  const Divider(height: 18),
                  _MoneyRow(
                    label: l10n.totalLabel,
                    value: CurrencyFormatter.formatPkr(
                      detail.netAmount,
                      currency: detail.currency,
                    ),
                    isTotal: true,
                  ),
                  if (detail.paymentStatus.isNotEmpty) ...[
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${l10n.bookingDetailPaymentHeading} (${detail.paymentMethod})',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: safar.mutedForeground,
                          ),
                        ),
                        StatusBadge(status: detail.paymentStatus),
                      ],
                    ),
                  ],
                  if (detail.totalRefunded > 0) ...[
                    const SizedBox(height: 10),
                    _MoneyRow(
                      label: l10n.refundDetailsTitle,
                      value: CurrencyFormatter.formatPkr(
                        detail.totalRefunded,
                        currency: detail.currency,
                      ),
                      valueColor: safar.statusInfo,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _buildActionBar(
    BuildContext context,
    AppLocalizations l10n,
    BookingDetail detail,
  ) {
    final safar = context.safarColors;
    final nowUtc = ref.read(serverClockProvider).nowUtc();
    final status = detail.normalizedStatus;
    final departed = detail.hasDeparted(nowUtc);
    final isExpiredPending = detail.expiresAtUtc != null &&
        !detail.expiresAtUtc!.isAfter(nowUtc);

    final children = <Widget>[];

    switch (status) {
      case 'PENDING' || 'INITIATED':
        if (!isExpiredPending) {
          children.add(
            PrimaryButton(
              label: l10n.payNowButton,
              onPressed: () => context.push(
                AppRoutes.payment,
                extra: PaymentScreenArgs(
                  pnr: detail.pnr,
                  booking: detail.toBookingCreated(),
                ),
              ),
            ),
          );
          if (!departed) {
            children.add(const SizedBox(height: 8));
            children.add(
              OutlinedButton(
                onPressed: () => _openAndRefreshOnReturn(
                  context.push(
                    AppRoutes.cancelBookingPath(detail.pnr),
                    extra: detail,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: safar.danger,
                  side: BorderSide(color: safar.danger),
                ),
                child: Text(l10n.cancelBookingLink),
              ),
            );
          }
        } else {
          children.add(
            PrimaryButton(
              label: l10n.searchAgain,
              onPressed: () => context.go(AppRoutes.home),
            ),
          );
        }
      case 'CONFIRMED':
        children.add(
          PrimaryButton(
            label: l10n.viewTicketsButton,
            onPressed: () => context.push(
              AppRoutes.ticketsPath(detail.pnr),
              extra: detail,
            ),
          ),
        );
        children.add(const SizedBox(height: 8));
        children.add(
          OutlinedButton.icon(
            onPressed: _isExportingPdf ? null : () => _downloadPdfPass(detail),
            icon: _isExportingPdf
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: Text(
              _isExportingPdf ? l10n.downloadingPdf : l10n.downloadPdfPass,
            ),
          ),
        );
        if (!departed) {
          children.add(const SizedBox(height: 8));
          children.add(
            Row(
              children: [
                if (detail.activeSeats.length > 1) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _openAndRefreshOnReturn(
                        context.push(
                          AppRoutes.cancelSeatsPath(detail.pnr),
                          extra: detail,
                        ),
                      ),
                      child: Text(l10n.cancelSeatsButton),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _openAndRefreshOnReturn(
                      context.push(
                        AppRoutes.cancelBookingPath(detail.pnr),
                        extra: detail,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: safar.danger,
                      side: BorderSide(color: safar.danger),
                    ),
                    child: Text(l10n.cancelBookingLink),
                  ),
                ),
              ],
            ),
          );
        }
      case 'PARTIALLY_CANCELLED':
        children.add(
          PrimaryButton(
            label: l10n.viewTicketsButton,
            onPressed: () => context.push(
              AppRoutes.ticketsPath(detail.pnr),
              extra: detail,
            ),
          ),
        );
        children.add(const SizedBox(height: 8));
        children.add(
          OutlinedButton(
            onPressed: () =>
                context.push(AppRoutes.refundHistoryPath(detail.pnr)),
            child: Text(l10n.refundDetailsButton),
          ),
        );
        if (!departed && detail.activeSeats.isNotEmpty) {
          children.add(const SizedBox(height: 8));
          children.add(
            Row(
              children: [
                if (detail.activeSeats.length > 1) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _openAndRefreshOnReturn(
                        context.push(
                          AppRoutes.cancelSeatsPath(detail.pnr),
                          extra: detail,
                        ),
                      ),
                      child: Text(l10n.cancelSeatsButton),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _openAndRefreshOnReturn(
                      context.push(
                        AppRoutes.cancelBookingPath(detail.pnr),
                        extra: detail,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: safar.danger,
                      side: BorderSide(color: safar.danger),
                    ),
                    child: Text(l10n.cancelBookingLink),
                  ),
                ),
              ],
            ),
          );
        }
      case 'CANCELLED' || 'REFUNDED':
        children.add(
          PrimaryButton(
            label: l10n.refundDetailsButton,
            onPressed: () =>
                context.push(AppRoutes.refundHistoryPath(detail.pnr)),
          ),
        );
      case 'EXPIRED' || 'FAILED':
        children.add(
          PrimaryButton(
            label: l10n.searchAgain,
            onPressed: () => context.go(AppRoutes.home),
          ),
        );
      case 'COMPLETED':
        children.add(
          PrimaryButton(
            label: l10n.viewTicketsButton,
            onPressed: () => context.push(
              AppRoutes.ticketsPath(detail.pnr),
              extra: detail,
            ),
          ),
        );
        children.add(const SizedBox(height: 8));
        children.add(
          OutlinedButton.icon(
            onPressed: _isExportingPdf ? null : () => _downloadPdfPass(detail),
            icon: _isExportingPdf
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: Text(
              _isExportingPdf ? l10n.downloadingPdf : l10n.downloadPdfPass,
            ),
          ),
        );
    }

    if (children.isEmpty) return null;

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
        children: children,
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isMono = false,
  });

  final String label;
  final String value;
  final bool isMono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: safar.mutedForeground,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: isMono
                  ? AppTypography.mono(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    )
                  : theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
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
              fontSize: isTotal ? 15 : 13,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
              color: valueColor ?? theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
