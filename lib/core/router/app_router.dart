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
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/presentation/screens/passenger_details_screen.dart';
import 'package:bus_app/features/booking_wizard/presentation/screens/seat_selection_screen.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';
import 'package:bus_app/features/bookings/presentation/screens/booking_detail_screen.dart';
import 'package:bus_app/features/bookings/presentation/screens/my_bookings_screen.dart';
import 'package:bus_app/features/bookings/presentation/screens/pnr_lookup_screen.dart';
import 'package:bus_app/features/cancellations/presentation/screens/cancel_booking_screen.dart';
import 'package:bus_app/features/cancellations/presentation/screens/cancel_seats_screen.dart';
import 'package:bus_app/features/cancellations/presentation/screens/refund_history_screen.dart';
import 'package:bus_app/features/payment/presentation/screens/checkout_return_screen.dart';
import 'package:bus_app/features/payment/presentation/screens/payment_screen.dart';
import 'package:bus_app/features/payment/presentation/screens/stripe_checkout_webview_screen.dart';
import 'package:bus_app/features/routes/presentation/screens/routes_screen.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/presentation/screens/home_screen.dart';
import 'package:bus_app/features/search/presentation/screens/location_picker_screen.dart';
import 'package:bus_app/features/search/presentation/screens/search_results_screen.dart';
import 'package:bus_app/features/tickets/presentation/screens/tickets_screen.dart';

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
      if (state.uri.scheme == 'safarline' && state.uri.host == 'checkout') {
        final qp = state.uri.query;
        return qp.isEmpty
            ? AppRoutes.checkoutReturn
            : '${AppRoutes.checkoutReturn}?$qp';
      }
      if (state.matchedLocation == '/return') {
        final qp = state.uri.query;
        return qp.isEmpty
            ? AppRoutes.checkoutReturn
            : '${AppRoutes.checkoutReturn}?$qp';
      }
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
        builder: (context, state) {
          PaymentScreenArgs? args;
          if (state.extra is PaymentScreenArgs) {
            args = state.extra as PaymentScreenArgs;
          } else if (state.extra is BookingCreated) {
            args = PaymentScreenArgs(booking: state.extra as BookingCreated);
          } else if (state.uri.queryParameters['pnr'] != null) {
            args = PaymentScreenArgs(pnr: state.uri.queryParameters['pnr']);
          }
          return PaymentScreen(args: args);
        },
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
        path: AppRoutes.stripeCheckout,
        builder: (context, state) {
          final args = state.extra is StripeCheckoutWebViewArgs
              ? state.extra as StripeCheckoutWebViewArgs
              : StripeCheckoutWebViewArgs(
                  checkoutUrl: state.uri.queryParameters['url'] ?? '',
                  pnr: state.uri.queryParameters['pnr'] ?? '',
                  sessionId: state.uri.queryParameters['session_id'],
                );
          return StripeCheckoutWebViewScreen(args: args);
        },
      ),
      GoRoute(
        path: AppRoutes.checkoutReturn,
        builder: (context, state) {
          final args = state.extra is CheckoutReturnArgs
              ? state.extra as CheckoutReturnArgs
              : CheckoutReturnArgs(
                  pnr: state.uri.queryParameters['pnr'],
                  sessionId: state.uri.queryParameters['session_id'],
                  returnStatus: state.uri.queryParameters['status'],
                );
          return CheckoutReturnScreen(args: args);
        },
      ),
      GoRoute(
        path: AppRoutes.pnrLookup,
        builder: (context, state) => const PnrLookupScreen(),
      ),
      GoRoute(
        path: AppRoutes.bookingDetail,
        builder: (context, state) => BookingDetailScreen(
          pnr: state.pathParameters['pnr'] ?? '',
          initialDetail: state.extra is BookingDetail
              ? state.extra as BookingDetail
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.tickets,
        builder: (context, state) => TicketsScreen(
          pnr: state.pathParameters['pnr'] ?? '',
          routeFallback: state.extra is BookingDetail
              ? (state.extra as BookingDetail).displayRoute
              : '',
        ),
      ),
      GoRoute(
        path: AppRoutes.cancelBooking,
        builder: (context, state) => CancelBookingScreen(
          pnr: state.pathParameters['pnr'] ?? '',
          initialDetail: state.extra is BookingDetail
              ? state.extra as BookingDetail
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.cancelSeats,
        builder: (context, state) => CancelSeatsScreen(
          pnr: state.pathParameters['pnr'] ?? '',
          initialDetail: state.extra is BookingDetail
              ? state.extra as BookingDetail
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.refundHistory,
        builder: (context, state) => RefundHistoryScreen(
          pnr: state.pathParameters['pnr'] ?? '',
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
                builder: (context, state) => const MyBookingsScreen(),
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
