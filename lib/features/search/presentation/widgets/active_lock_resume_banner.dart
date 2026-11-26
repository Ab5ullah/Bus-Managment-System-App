import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/server_clock.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';

/// Resumable active seat-hold banner displayed on SCR-020 Home for logged-in
/// customers with an active lock.
class ActiveLockResumeBanner extends ConsumerStatefulWidget {
  const ActiveLockResumeBanner({
    super.key,
    required this.lock,
    required this.onContinue,
    this.onExpired,
  });

  final ActiveLockSummary lock;
  final VoidCallback onContinue;
  final VoidCallback? onExpired;

  @override
  ConsumerState<ActiveLockResumeBanner> createState() =>
      _ActiveLockResumeBannerState();
}

class _ActiveLockResumeBannerState
    extends ConsumerState<ActiveLockResumeBanner> {
  Timer? _timer;
  late int _remainingSeconds;
  bool _expiredNotified = false;

  @override
  void initState() {
    super.initState();
    _recompute();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _recompute());
  }

  @override
  void didUpdateWidget(covariant ActiveLockResumeBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lock != widget.lock) {
      _expiredNotified = false;
      _recompute();
    }
  }

  void _recompute() {
    final next = ref
        .read(serverClockProvider)
        .remainingSecondsUntil(widget.lock.lockedUntilUtc);
    if (mounted) {
      setState(() => _remainingSeconds = next);
    } else {
      _remainingSeconds = next;
    }
    if (next <= 0 && !_expiredNotified) {
      _expiredNotified = true;
      _timer?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onExpired?.call();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remainingSeconds <= 0) return const SizedBox.shrink();

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final isWarning =
        _remainingSeconds < AppConstants.lockWarningThresholdSeconds;
    final accent = isWarning ? safar.statusWarning : theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: AppRadii.card,
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              borderRadius: AppRadii.control,
            ),
            child: Icon(Icons.timer_outlined, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.activeHoldTitle,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (widget.lock.seatsDisplay.isNotEmpty)
                      Text(
                        widget.lock.seatsDisplay,
                        style: AppTypography.mono(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    Text(
                      DateTimeUtils.formatCountdown(_remainingSeconds),
                      style: AppTypography.mono(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: widget.onContinue,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: Text(l10n.continueBooking),
          ),
        ],
      ),
    );
  }
}
