import 'package:flutter/material.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';

/// GC-03: Status badge pill using exact colors from Spec Section 6.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
    this.labelOverride,
  });

  final String status;
  final String? labelOverride;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toUpperCase();
    final safar = context.safarColors;
    final l10n = context.l10n;
    final color = _colorForStatus(normalized, safar);
    final label = labelOverride ?? l10n.statusLabel(normalized);

    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }

  static Color _colorForStatus(String status, SafarThemeExtension safar) {
    return switch (status) {
      'CONFIRMED' ||
      'COMPLETED' ||
      'ACTIVE' ||
      'SUCCESS' ||
      'BOARDED' ||
      'PROCESSED' =>
        safar.statusSuccess,
      'ISSUED' || 'SCHEDULED' || 'APPROVED' => safar.statusInfo,
      'PENDING' ||
      'INITIATED' ||
      'BOARDING' ||
      'PARTIALLY_CANCELLED' ||
      'REQUESTED' =>
        safar.statusWarning,
      'CANCELLED' || 'FAILED' || 'EXPIRED' || 'NO_SHOW' => safar.danger,
      'REFUNDED' || 'RETIRED' => safar.statusNeutral,
      _ => safar.statusNeutral,
    };
  }
}
