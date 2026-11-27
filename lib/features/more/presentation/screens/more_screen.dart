import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/bootstrap/presentation/providers/bootstrap_provider.dart';

/// SCR-070: More / Help Menu (4th Bottom Nav tab).
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final auth = ref.watch(authSessionProvider);
    final versionAsync = ref.watch(appVersionProvider);
    final versionLabel = versionAsync.asData?.value ?? '1.0.0';

    return Scaffold(
      appBar: SafarAppBar(
        title: l10n.navMore,
        showBack: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          if (auth.isAuthenticated && auth.user != null)
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          theme.colorScheme.primary.withValues(alpha: 0.14),
                      child: Text(
                        auth.user!.initials,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      auth.user!.fullName,
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      auth.user!.phone,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: safar.mutedForeground,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.profile),
                  ),
                  Divider(height: 1, color: safar.border),
                  ListTile(
                    leading: const Icon(Icons.person_outline_rounded),
                    title: Text(l10n.profileTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.profile),
                  ),
                  Divider(height: 1, color: safar.border),
                  ListTile(
                    leading: const Icon(Icons.group_outlined),
                    title: Text(l10n.savedPassengersTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.savedPassengers),
                  ),
                ],
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.guestProfileTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: l10n.logIn,
                            onPressed: () => context.push(
                              AppRoutes.login,
                              extra: const LoginRouteArgs(
                                returnTo: AppRoutes.more,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              onPressed: () => context.push(
                                AppRoutes.register,
                                extra: const RegisterRouteArgs(
                                  returnTo: AppRoutes.more,
                                ),
                              ),
                              child: Text(l10n.createAccount),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(l10n.settingsTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.settings),
                ),
                Divider(height: 1, color: safar.border),
                ListTile(
                  leading: const Icon(Icons.help_outline_rounded),
                  title: Text(l10n.faqTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.faq),
                ),
                Divider(height: 1, color: safar.border),
                ListTile(
                  leading: const Icon(Icons.support_agent_outlined),
                  title: Text(l10n.contactSupportTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.contactSupport),
                ),
                Divider(height: 1, color: safar.border),
                ListTile(
                  leading: const Icon(Icons.policy_outlined),
                  title: Text(l10n.termsAndRefundTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.termsPolicy),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              '${l10n.appName} · ${l10n.versionLabel} $versionLabel',
              style: theme.textTheme.bodySmall?.copyWith(
                color: safar.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
