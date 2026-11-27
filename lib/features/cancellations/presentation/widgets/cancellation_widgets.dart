import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';
import 'package:bus_app/features/cancellations/presentation/providers/cancellations_provider.dart';

/// Refund estimate card shared between `SCR-043` Cancel Booking and `SCR-044`
/// Cancel Seats.
class RefundEstimateCard extends StatelessWidget {
  const RefundEstimateCard({
    super.key,
    required this.isLoading,
    this.estimate,
    this.errorMessage,
    this.emptyHint,
    this.onRetry,
    this.onViewPolicy,
  });

  final bool isLoading;
  final RefundEstimate? estimate;
  final String? errorMessage;
  final String? emptyHint;
  final VoidCallback? onRetry;
  final VoidCallback? onViewPolicy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.refundEstimateHeading,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (onViewPolicy != null)
                  TextButton(
                    onPressed: onViewPolicy,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(l10n.viewRefundPolicyLink),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (isLoading) ...[
              const SkeletonLoader(height: 18),
              const SizedBox(height: 8),
              const SkeletonLoader(height: 18),
              const SizedBox(height: 8),
              const SkeletonLoader(height: 28),
            ] else if (errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: safar.danger.withValues(alpha: 0.1),
                  borderRadius: AppRadii.control,
                  border: Border.all(
                    color: safar.danger.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      errorMessage!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: safar.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (onRetry != null) ...[
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: onRetry,
                        child: Text(l10n.tryAgain),
                      ),
                    ],
                  ],
                ),
              ),
            ] else if (estimate == null) ...[
              Text(
                emptyHint ?? l10n.selectAtLeastOneSeat,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: safar.mutedForeground,
                ),
              ),
            ] else ...[
              if (estimate!.policyName.isNotEmpty)
                _EstimateLine(
                  label: l10n.policyLabel,
                  value: estimate!.policyName,
                  isMono: false,
                ),
              _EstimateLine(
                label: l10n.refundPercentageLabel,
                value: '${estimate!.refundPercentage.toStringAsFixed(0)}%',
              ),
              _EstimateLine(
                label: l10n.fareRefundedLabel,
                value: CurrencyFormatter.formatPkr(
                  estimate!.fareRefunded,
                  currency: estimate!.currency,
                ),
              ),
              _EstimateLine(
                label: l10n.taxRefundedLabel,
                value: CurrencyFormatter.formatPkr(
                  estimate!.taxRefunded,
                  currency: estimate!.currency,
                ),
              ),
              if (estimate!.cancellationFee > 0)
                _EstimateLine(
                  label: l10n.cancellationFeeLabel,
                  value:
                      '-${CurrencyFormatter.formatPkr(estimate!.cancellationFee, currency: estimate!.currency)}',
                  valueColor: safar.danger,
                ),
              _EstimateLine(
                label: l10n.nonRefundableServiceFeeLabel,
                value: CurrencyFormatter.formatPkr(
                  estimate!.nonRefundableServiceFee,
                  currency: estimate!.currency,
                ),
              ),
              const Divider(height: 18),
              _EstimateLine(
                label: l10n.youWillReceiveLabel,
                value: CurrencyFormatter.formatPkr(
                  estimate!.netRefundAmount,
                  currency: estimate!.currency,
                ),
                isTotal: true,
                valueColor: estimate!.isNonRefundable
                    ? safar.danger
                    : safar.statusSuccess,
              ),
              if (estimate!.isNonRefundable) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: safar.statusWarning.withValues(alpha: 0.12),
                    borderRadius: AppRadii.control,
                    border: Border.all(
                      color: safar.statusWarning.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: safar.statusWarning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.cancelDialogNonRefundable,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _EstimateLine extends StatelessWidget {
  const _EstimateLine({
    required this.label,
    required this.value,
    this.isMono = true,
    this.isTotal = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isMono;
  final bool isTotal;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: isTotal
                  ? theme.textTheme.titleMedium
                  : theme.textTheme.bodyMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: isMono
                  ? AppTypography.mono(
                      fontSize: isTotal ? 16 : 13,
                      fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
                      color: valueColor ?? theme.colorScheme.onSurface,
                    )
                  : theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: valueColor ?? theme.colorScheme.onSurface,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// D-07: Destructive cancellation confirmation dialog executing the cancel API
/// with inline spinner and inline error banner on failure (Spec Section 8).
Future<CancellationResult?> showConfirmCancellationDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required double netRefundAmount,
  required String currency,
  required Future<Result<CancellationResult>> Function() onExecuteCancel,
}) {
  return showDialog<CancellationResult>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _ConfirmCancellationDialog(
      title: title,
      confirmLabel: confirmLabel,
      netRefundAmount: netRefundAmount,
      currency: currency,
      onExecuteCancel: onExecuteCancel,
    ),
  );
}

class _ConfirmCancellationDialog extends StatefulWidget {
  const _ConfirmCancellationDialog({
    required this.title,
    required this.confirmLabel,
    required this.netRefundAmount,
    required this.currency,
    required this.onExecuteCancel,
  });

  final String title;
  final String confirmLabel;
  final double netRefundAmount;
  final String currency;
  final Future<Result<CancellationResult>> Function() onExecuteCancel;

  @override
  State<_ConfirmCancellationDialog> createState() =>
      _ConfirmCancellationDialogState();
}

class _ConfirmCancellationDialogState
    extends State<_ConfirmCancellationDialog> {
  bool _isSubmitting = false;
  String? _errorText;

  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    final res = await widget.onExecuteCancel();
    if (!mounted) return;
    res.when(
      success: (result) {
        Navigator.of(context).pop(result);
      },
      failure: (failure) {
        setState(() {
          _isSubmitting = false;
          _errorText = ErrorMessageMapper.resolve(failure, context.l10n);
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final safar = context.safarColors;
    final body = widget.netRefundAmount <= 0
        ? l10n.cancelDialogNonRefundable
        : '${l10n.cancelDialogRefundPrefix} ${CurrencyFormatter.formatPkr(widget.netRefundAmount, currency: widget.currency)} ${l10n.cancelDialogRefundSuffix}';

    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(body),
          if (_errorText != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: safar.danger.withValues(alpha: 0.1),
                borderRadius: AppRadii.control,
                border: Border.all(color: safar.danger.withValues(alpha: 0.35)),
              ),
              child: Text(
                _errorText!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: safar.danger,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.dialogKeep),
        ),
        TextButton(
          onPressed: _isSubmitting ? null : _submit,
          style: TextButton.styleFrom(foregroundColor: safar.danger),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Modal bottom sheet displaying live cancellation tiers from
/// `GET /api/cancellations/policies/` (`SCR-043` / `SCR-073`).
Future<void> showRefundPolicySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const _RefundPolicySheetBody(),
  );
}

class _RefundPolicySheetBody extends ConsumerStatefulWidget {
  const _RefundPolicySheetBody();

  @override
  ConsumerState<_RefundPolicySheetBody> createState() =>
      _RefundPolicySheetBodyState();
}

class _RefundPolicySheetBodyState
    extends ConsumerState<_RefundPolicySheetBody> {
  List<CancellationPolicyTier> _tiers = const [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final res = await ref.read(getCancellationPoliciesUseCaseProvider).call();
    if (!mounted) return;
    res.when(
      success: (list) => setState(() {
        _tiers = list;
        _isLoading = false;
      }),
      failure: (_) => setState(() => _isLoading = false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.refundPoliciesTitle,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const SkeletonLoader(height: 120)
            else if (_tiers.isEmpty)
              Text(
                l10n.cancelDialogNonRefundable,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: safar.mutedForeground,
                ),
              )
            else
              ..._tiers.map(
                (t) => Padding(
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.name, style: theme.textTheme.titleSmall),
                              if (t.description.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  t.description,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: safar.mutedForeground,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${t.refundPercentage.toStringAsFixed(0)}%',
                          style: AppTypography.mono(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
