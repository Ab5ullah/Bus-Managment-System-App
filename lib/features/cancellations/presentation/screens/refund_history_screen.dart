import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/core/widgets/status_badge.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';
import 'package:bus_app/features/cancellations/presentation/providers/cancellations_provider.dart';

/// SCR-045: Refund History — shows refund audit records for a PNR via
/// `GET /api/cancellations/refunds/{pnr}/`.
class RefundHistoryScreen extends ConsumerStatefulWidget {
  const RefundHistoryScreen({
    super.key,
    required this.pnr,
  });

  final String pnr;

  @override
  ConsumerState<RefundHistoryScreen> createState() =>
      _RefundHistoryScreenState();
}

class _RefundHistoryScreenState extends ConsumerState<RefundHistoryScreen> {
  List<RefundRecord> _refunds = const [];
  bool _isLoading = true;
  String? _errorMessage;

  String get _normalizedPnr => widget.pnr.trim().toUpperCase();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadRefunds();
    });
  }

  Future<void> _loadRefunds() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final res =
        await ref.read(getRefundHistoryUseCaseProvider).call(_normalizedPnr);
    if (!mounted) return;

    res.when(
      success: (list) => setState(() {
        _refunds = list;
        _isLoading = false;
      }),
      failure: (failure) => setState(() {
        _isLoading = false;
        _errorMessage = ErrorMessageMapper.resolve(failure, context.l10n);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: SafarAppBar(
        title: l10n.refundDetailsTitle,
        subtitle: _normalizedPnr,
      ),
      body: _buildBody(context, l10n),
    );
  }

  Widget _buildBody(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            SkeletonLoader(height: 112),
            SizedBox(height: 12),
            SkeletonLoader(height: 112),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return ErrorView(
        message: _errorMessage!,
        onRetry: _loadRefunds,
      );
    }

    if (_refunds.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadRefunds,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 48),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 40,
                      color: safar.mutedForeground,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.noRefundsForBooking,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadRefunds,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: _refunds.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = _refunds[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.refundNumberLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: safar.mutedForeground,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.refundNumber,
                              style: AppTypography.mono(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(status: item.status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        CurrencyFormatter.formatPkr(
                          item.netRefundAmount,
                          currency: item.currency,
                        ),
                        style: AppTypography.mono(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      if (item.createdAtUtc != null)
                        Text(
                          DateTimeUtils.formatDateTime(
                            item.createdAtUtc!,
                            locale: l10n.locale.languageCode,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: safar.mutedForeground,
                          ),
                        ),
                    ],
                  ),
                  if (item.seatNumbers.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${l10n.seatLabel}: ${item.seatNumbers.join(', ')}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: safar.mutedForeground,
                      ),
                    ),
                  ],
                  if (item.isProcessed) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: safar.statusInfo.withValues(alpha: 0.1),
                        borderRadius: AppRadii.control,
                      ),
                      child: Text(
                        l10n.refundProcessedInfo,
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
          );
        },
      ),
    );
  }
}
