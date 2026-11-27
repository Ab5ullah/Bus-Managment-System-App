import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/server_clock.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';

/// GC-04: Live 10-minute seat-hold countdown banner synced to [ServerClock].
///
/// Switches from neutral tone to warning/danger when fewer than
/// [AppConstants.lockWarningThresholdSeconds] (120s) remain, and invokes
/// [onExpired] once when reaching `00:00`.
class LockCountdownBanner extends ConsumerStatefulWidget {
  const LockCountdownBanner({
    super.key,
    required this.lockedUntilUtc,
    this.label,
    this.onExpired,
    this.trailing,
  });

  final DateTime lockedUntilUtc;
  final String? label;
  final VoidCallback? onExpired;
  final Widget? trailing;

  @override
  ConsumerState<LockCountdownBanner> createState() =>
      _LockCountdownBannerState();
}

class _LockCountdownBannerState extends ConsumerState<LockCountdownBanner>
    with WidgetsBindingObserver {
  Timer? _timer;
  late int _remainingSeconds;
  bool _expiredTriggered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _recomputeRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _recomputeRemaining();
    });
  }

  @override
  void didUpdateWidget(covariant LockCountdownBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lockedUntilUtc != widget.lockedUntilUtc) {
      _expiredTriggered = false;
      _recomputeRemaining();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _recomputeRemaining();
    }
  }

  void _recomputeRemaining() {
    final clock = ref.read(serverClockProvider);
    final next = clock.remainingSecondsUntil(widget.lockedUntilUtc);
    if (mounted) {
      setState(() => _remainingSeconds = next);
    } else {
      _remainingSeconds = next;
    }
    if (next <= 0 && !_expiredTriggered) {
      _expiredTriggered = true;
      _timer?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onExpired?.call();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safar = context.safarColors;
    final l10n = context.l10n;
    final isCritical = _remainingSeconds <= 30;
    final isWarning =
        _remainingSeconds < AppConstants.lockWarningThresholdSeconds;

    final accentColor = isCritical
        ? safar.danger
        : isWarning
            ? safar.statusWarning
            : Theme.of(context).colorScheme.primary;

    final bgColor = isWarning || isCritical
        ? accentColor.withValues(alpha: 0.12)
        : safar.secondarySurface;

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 16,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(bottom: BorderSide(color: safar.border)),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 18, color: accentColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.label ?? l10n.seatsHeldForYou,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 10,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              DateTimeUtils.formatCountdown(_remainingSeconds),
              style: AppTypography.mono(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
            ),
          ),
          if (widget.trailing != null) ...[
            const SizedBox(width: 8),
            widget.trailing!,
          ],
        ],
      ),
    );
  }
}
