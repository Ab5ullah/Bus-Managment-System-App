import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/features/bootstrap/domain/entities/bootstrap_outcome.dart';
import 'package:bus_app/features/bootstrap/presentation/providers/bootstrap_provider.dart';

/// SCR-001: Splash Screen.
///
/// Loads remote `app-config`, verifies minimum supported app version, silently
/// refreshes any existing session token, and routes to Onboarding, Update
/// Required / Maintenance, or Home.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _navigated = false;

  void _navigateToDestination(BootstrapOutcome outcome) {
    if (_navigated || !mounted) return;
    _navigated = true;
    final target = switch (outcome.destination) {
      BootstrapDestination.onboarding => AppRoutes.onboarding,
      BootstrapDestination.updateRequired => AppRoutes.updateRequired,
      BootstrapDestination.maintenance => AppRoutes.maintenance,
      BootstrapDestination.home => AppRoutes.home,
    };
    context.go(target);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<BootstrapOutcome>>(
      bootstrapControllerProvider,
      (_, next) {
        next.whenData(_navigateToDestination);
      },
    );

    final state = ref.watch(bootstrapControllerProvider);
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final l10n = context.l10n;

    if (state case AsyncData(:final value)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateToDestination(value);
      });
    }

    return Scaffold(
      body: SafeArea(
        child: state.when(
          data: (_) => _SplashBrandView(theme: theme, safar: safar, l10n: l10n),
          loading: () =>
              _SplashBrandView(theme: theme, safar: safar, l10n: l10n),
          error: (error, _) => ErrorView(
            message: error is BootstrapFailureException
                ? error.message
                : l10n.errorConfigLoad,
            onRetry: () =>
                ref.read(bootstrapControllerProvider.notifier).retry(),
          ),
        ),
      ),
    );
  }
}

class _SplashBrandView extends StatelessWidget {
  const _SplashBrandView({
    required this.theme,
    required this.safar,
    required this.l10n,
  });

  final ThemeData theme;
  final SafarThemeExtension safar;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final primary = theme.colorScheme.primary;
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Spacer(),
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: primary.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Icon(
                Icons.directions_bus_rounded,
                size: 46,
                color: primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.appName,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge?.copyWith(
                color: primary,
                letterSpacing: -0.6,
              ),
            ),
            const Spacer(),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.loading,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: safar.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
