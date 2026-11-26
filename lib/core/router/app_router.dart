import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/safar_bottom_nav_shell.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/auth/presentation/screens/forgot_password_request_screen.dart';
import 'package:bus_app/features/auth/presentation/screens/forgot_password_reset_screen.dart';
import 'package:bus_app/features/auth/presentation/screens/login_screen.dart';
import 'package:bus_app/features/auth/presentation/screens/register_screen.dart';
import 'package:bus_app/features/auth/presentation/screens/verify_otp_screen.dart';
import 'package:bus_app/features/bootstrap/presentation/screens/onboarding_screen.dart';
import 'package:bus_app/features/bootstrap/presentation/screens/splash_screen.dart';
import 'package:bus_app/features/bootstrap/presentation/screens/update_required_screen.dart';
import 'package:bus_app/features/booking_wizard/presentation/screens/passenger_details_screen.dart';
import 'package:bus_app/features/booking_wizard/presentation/screens/seat_selection_screen.dart';
import 'package:bus_app/features/routes/presentation/screens/routes_screen.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/presentation/screens/home_screen.dart';
import 'package:bus_app/features/search/presentation/screens/location_picker_screen.dart';
import 'package:bus_app/features/search/presentation/screens/search_results_screen.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

const _guestOnlyRoutes = {
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.forgotPasswordRequest,
  AppRoutes.forgotPasswordReset,
};

final _routerRefreshNotifierProvider = Provider<_RouterRefreshNotifier>((ref) {
  final notifier = _RouterRefreshNotifier();
  ref.listen<AuthSessionState>(authSessionProvider, (_, _) {
    notifier.notify();
  });
  ref.onDispose(notifier.dispose);
  return notifier;
});

class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ref.watch(_routerRefreshNotifierProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final isLoggedIn = ref.read(authSessionProvider).isAuthenticated;
      final path = state.matchedLocation;
      if (isLoggedIn && _guestOnlyRoutes.contains(path)) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.updateRequired,
        builder: (context, state) =>
            const UpdateRequiredScreen(isMaintenance: false),
      ),
      GoRoute(
        path: AppRoutes.maintenance,
        builder: (context, state) =>
            const UpdateRequiredScreen(isMaintenance: true),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) {
          final args = state.extra is LoginRouteArgs
              ? state.extra as LoginRouteArgs
              : null;
          return LoginScreen(args: args);
        },
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) {
          final args = state.extra is RegisterRouteArgs
              ? state.extra as RegisterRouteArgs
              : null;
          return RegisterScreen(args: args);
        },
      ),
      GoRoute(
        path: AppRoutes.verifyOtp,
        builder: (context, state) {
          final args = state.extra is VerifyOtpRouteArgs
              ? state.extra as VerifyOtpRouteArgs
              : VerifyOtpRouteArgs(
                  identifier: state.uri.queryParameters['identifier'] ?? '',
                );
          return VerifyOtpScreen(args: args);
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordRequest,
        builder: (context, state) {
          final args = state.extra is LoginRouteArgs
              ? state.extra as LoginRouteArgs
              : null;
          return ForgotPasswordRequestScreen(args: args);
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordReset,
        builder: (context, state) {
          final args = state.extra is ForgotPasswordResetArgs
              ? state.extra as ForgotPasswordResetArgs
              : ForgotPasswordResetArgs(
                  identifier: state.uri.queryParameters['identifier'] ?? '',
                );
          return ForgotPasswordResetScreen(args: args);
        },
      ),
      GoRoute(
        path: AppRoutes.locationPicker,
        builder: (context, state) => const LocationPickerScreen(),
      ),
      GoRoute(
        path: AppRoutes.searchResults,
        builder: (context, state) {
          final query = state.extra is SearchTripsQuery
              ? state.extra as SearchTripsQuery
              : SearchTripsQuery(
                  origin: state.uri.queryParameters['origin'] ?? '',
                  destination: state.uri.queryParameters['destination'] ?? '',
                );
          return SearchResultsScreen(initialQuery: query);
        },
      ),
      GoRoute(
        path: AppRoutes.seatSelection,
        builder: (context, state) => SeatSelectionScreen(
          trip: state.extra is TripSummary ? state.extra as TripSummary : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.passengerDetails,
        builder: (context, state) => PassengerDetailsScreen(
          resumedLock: state.extra is ActiveLockSummary
              ? state.extra as ActiveLockSummary
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.payment,
        builder: (context, state) => _ModulePendingScreen(
          title: 'Payment',
          icon: Icons.payment_rounded,
          subtitle: 'SCR-032 (Module 5)',
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => _ModulePendingScreen(
          title: context.l10n.appName,
          icon: Icons.person_outline_rounded,
          subtitle: 'SCR-050 (Module 7)',
        ),
      ),
      GoRoute(
        path: AppRoutes.termsPolicy,
        builder: (context, state) => _TermsPlaceholderScreen(),
      ),
      GoRoute(
        path: AppRoutes.checkoutReturn,
        builder: (context, state) => _ModulePendingScreen(
          title: 'Checkout Return',
          icon: Icons.verified_outlined,
          subtitle:
              'session_id=${state.uri.queryParameters['session_id'] ?? ''}',
          showBack: false,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return SafarBottomNavShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.routes,
                builder: (context, state) => const RoutesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.myBookings,
                builder: (context, state) => _ModulePendingScreen(
                  title: context.l10n.navMyBookings,
                  icon: Icons.confirmation_number_outlined,
                  subtitle: 'SCR-040 (Module 6)',
                  showBack: false,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.more,
                builder: (context, state) => _ModulePendingScreen(
                  title: context.l10n.navMore,
                  icon: Icons.menu_rounded,
                  subtitle: 'SCR-070 (Module 7)',
                  showBack: false,
                ),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => _ModulePendingScreen(
      title: context.l10n.appName,
      icon: Icons.explore_outlined,
      subtitle: context.l10n.comingSoonModule,
      showBack: false,
    ),
  );
});

class _TermsPlaceholderScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: SafarAppBar(title: l10n.termsAndPolicyLink),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          l10n.termsPlaceholderBody,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}

class _ModulePendingScreen extends StatelessWidget {
  const _ModulePendingScreen({
    required this.title,
    required this.icon,
    required this.subtitle,
    this.showBack = true,
  });

  final String title;
  final IconData icon;
  final String subtitle;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final l10n = context.l10n;

    return Scaffold(
      appBar: SafarAppBar(title: title, showBack: showBack),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 42, color: theme.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(title, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    '$subtitle · ${l10n.comingSoonModule}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
