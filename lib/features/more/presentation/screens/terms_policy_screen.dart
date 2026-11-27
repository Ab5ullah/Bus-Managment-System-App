import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';
import 'package:bus_app/features/cancellations/presentation/providers/cancellations_provider.dart';

/// SCR-073: Terms & Refund Policy — displays passenger booking terms plus live
/// refund policy tiers fetched from `GET /api/cancellations/policies/` (hides
/// policy table gracefully if offline or request fails).
class TermsPolicyScreen extends ConsumerStatefulWidget {
  const TermsPolicyScreen({super.key});

  @override
  ConsumerState<TermsPolicyScreen> createState() => _TermsPolicyScreenState();
}

class _TermsPolicyScreenState extends ConsumerState<TermsPolicyScreen> {
  List<CancellationPolicyTier> _tiers = const [];
  bool _isLoadingPolicies = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPolicies());
  }

  Future<void> _loadPolicies() async {
    final res = await ref.read(getCancellationPoliciesUseCaseProvider).call();
    if (!mounted) return;
    res.when(
      success: (list) => setState(() {
        _tiers = list;
        _isLoadingPolicies = false;
      }),
      failure: (_) => setState(() {
        _tiers = const [];
        _isLoadingPolicies = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Scaffold(
      appBar: SafarAppBar(title: l10n.termsAndRefundTitle),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.termsHeading, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    l10n.termsFullBody,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoadingPolicies) ...[
            const SizedBox(height: 12),
            const SkeletonLoader(height: 140),
          ] else if (_tiers.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.refundPoliciesTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    ..._tiers.map(
                      (tier) => Padding(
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
                                    Text(
                                      tier.name,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    if (tier.description.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        tier.description,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: safar.mutedForeground,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '${tier.refundPercentage.toStringAsFixed(0)}%',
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
            ),
          ],
        ],
      ),
    );
  }
}
