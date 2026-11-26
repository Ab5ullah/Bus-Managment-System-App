import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/features/bootstrap/domain/entities/bootstrap_outcome.dart';
import 'package:bus_app/features/bootstrap/presentation/providers/bootstrap_provider.dart';

/// SCR-003: Forced Update Required / Maintenance blocking screen.
class UpdateRequiredScreen extends ConsumerStatefulWidget {
  const UpdateRequiredScreen({
    super.key,
    this.isMaintenance = false,
  });

  final bool isMaintenance;

  @override
  ConsumerState<UpdateRequiredScreen> createState() =>
      _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends ConsumerState<UpdateRequiredScreen> {
  bool _retrying = false;

  Future<void> _openStore() async {
    final storeUrl = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
        ? AppConstants.iosStoreUrl
        : AppConstants.androidStoreUrl;
    final uri = Uri.parse(storeUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _retryMaintenanceCheck() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    await ref.read(bootstrapControllerProvider.notifier).retry();
    if (!mounted) return;
    setState(() => _retrying = false);

    final nextState = ref.read(bootstrapControllerProvider);
    nextState.whenData((outcome) {
      if (!mounted) return;
      if (outcome.destination == BootstrapDestination.home) {
        context.go(AppRoutes.home);
      } else if (outcome.destination == BootstrapDestination.onboarding) {
        context.go(AppRoutes.onboarding);
      } else if (outcome.destination == BootstrapDestination.updateRequired) {
        context.go(AppRoutes.updateRequired);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final primary = theme.colorScheme.primary;

    final title = widget.isMaintenance
        ? l10n.maintenanceTitle
        : l10n.updateRequiredTitle;
    final body = widget.isMaintenance
        ? l10n.maintenanceBody
        : l10n.updateRequiredBody;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: (widget.isMaintenance
                                ? safar.statusWarning
                                : primary)
                            .withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.isMaintenance
                            ? Icons.construction_rounded
                            : Icons.system_update_rounded,
                        size: 48,
                        color:
                            widget.isMaintenance ? safar.statusWarning : primary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      body,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: safar.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (widget.isMaintenance)
                      PrimaryButton(
                        label: l10n.tryAgain,
                        isLoading: _retrying,
                        onPressed: _retryMaintenanceCheck,
                      )
                    else
                      PrimaryButton(
                        label: l10n.updateNow,
                        onPressed: _openStore,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
