import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/profile/presentation/providers/profile_provider.dart';

/// SCR-072: Contact Support screen with Call & Email actions.
class ContactSupportScreen extends ConsumerWidget {
  const ContactSupportScreen({super.key});

  static const String _supportPhone = '+9251111723270';
  static const String _supportPhoneDisplay = '+92-51-111-723-270';
  static const String _supportEmail = 'support@safarline.pk';

  Future<void> _callSupport(BuildContext context, WidgetRef ref) async {
    final launched =
        await ref.read(supportActionLauncherProvider).launchPhone(_supportPhone);
    if (!launched && context.mounted) {
      AppSnackbar.showInfo(context, context.l10n.supportLaunchUnavailable);
    }
  }

  Future<void> _emailSupport(BuildContext context, WidgetRef ref) async {
    final launched = await ref
        .read(supportActionLauncherProvider)
        .launchEmail(_supportEmail, subject: 'SafarLine Passenger Support');
    if (!launched && context.mounted) {
      AppSnackbar.showInfo(context, context.l10n.supportLaunchUnavailable);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Scaffold(
      appBar: SafarAppBar(title: l10n.contactSupportTitle),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.supportHoursLabel,
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.supportHoursValue,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                  const Divider(height: 24),
                  Text(
                    l10n.phoneLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _supportPhoneDisplay,
                    style: AppTypography.mono(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.emailOptionalLabel.replaceAll(' (optional)', ''),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _supportEmail,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: () => _callSupport(context, ref),
                            icon: const Icon(Icons.call_outlined, size: 18),
                            label: Text(l10n.callSupportButton),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: () => _emailSupport(context, ref),
                            icon: const Icon(Icons.mail_outline, size: 18),
                            label: Text(l10n.emailSupportButton),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
