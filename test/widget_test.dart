import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bus_app/app.dart';
import 'package:bus_app/core/config/app_config.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/bootstrap/domain/entities/bootstrap_outcome.dart';
import 'package:bus_app/features/bootstrap/domain/repositories/bootstrap_repository.dart';
import 'package:bus_app/features/bootstrap/presentation/providers/bootstrap_provider.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/domain/entities/popular_route.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/domain/repositories/search_repository.dart';
import 'package:bus_app/features/search/presentation/providers/search_provider.dart';

class _StubSearchRepository implements SearchRepository {
  @override
  Future<void> addRecentLocation(String label) async {}

  @override
  Future<Result<ActiveLockSummary?>> getActiveLock() async =>
      const Result.success(null);

  @override
  Future<Result<List<PopularRoute>>> getPopularRoutes() async =>
      const Result.success([]);

  @override
  List<String> getRecentLocations() => const [];

  @override
  Future<Result<TripSearchPage>> searchTrips(SearchTripsQuery query) async =>
      const Result.success(
        TripSearchPage(trips: [], totalResults: 0, page: 1, hasMore: false),
      );
}

class _StubBootstrapRepository implements BootstrapRepository {
  _StubBootstrapRepository(this.result);

  Result<BootstrapOutcome> result;
  bool onboardingCompleted = false;

  @override
  Future<void> completeOnboarding() async {
    onboardingCompleted = true;
  }

  @override
  AppConfig getCachedOrDefaultConfig() => AppConfig.defaults;

  @override
  Future<Result<BootstrapOutcome>> initialize({
    required String currentAppVersion,
  }) async {
    return result;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Splash shows ErrorView and retries into Onboarding then Home',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = _StubBootstrapRepository(
      const Result.failure(NetworkFailure()),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          bootstrapRepositoryProvider.overrideWithValue(repo),
          searchRepositoryProvider.overrideWithValue(_StubSearchRepository()),
          appVersionProvider.overrideWith((ref) async => '1.0.0'),
          connectivityStreamProvider.overrideWith((ref) => Stream.value(true)),
        ],
        child: const SafarLineApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsOneWidget);

    repo.result = const Result.success(
      BootstrapOutcome(
        destination: BootstrapDestination.onboarding,
        config: AppConfig.defaults,
        isAuthenticated: false,
      ),
    );

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Find your bus'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(repo.onboardingCompleted, isTrue);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Routes'), findsOneWidget);
    expect(find.text('My Bookings'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
  });

  testWidgets('Switching locale to Urdu renders RTL layout and Urdu strings',
      (tester) async {
    SharedPreferences.setMockInitialValues({'safarline_locale': 'ur'});
    final prefs = await SharedPreferences.getInstance();
    final repo = _StubBootstrapRepository(
      const Result.success(
        BootstrapOutcome(
          destination: BootstrapDestination.home,
          config: AppConfig.defaults,
          isAuthenticated: false,
        ),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          bootstrapRepositoryProvider.overrideWithValue(repo),
          searchRepositoryProvider.overrideWithValue(_StubSearchRepository()),
          appVersionProvider.overrideWith((ref) async => '1.0.0'),
          connectivityStreamProvider.overrideWith((ref) => Stream.value(true)),
        ],
        child: const SafarLineApp(),
      ),
    );

    await tester.pumpAndSettle();

    final scaffoldContext = tester.element(find.byType(Scaffold).first);
    expect(Directionality.of(scaffoldContext), TextDirection.rtl);
    expect(AppLocalizations.of(scaffoldContext).navHome, 'ہوم');
    expect(find.text('ہوم'), findsWidgets);
  });

  testWidgets('Splash brand logo and title are horizontally centered',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appVersionProvider.overrideWith((ref) async => '1.0.0'),
          connectivityStreamProvider.overrideWith((ref) => Stream.value(true)),
          bootstrapControllerProvider.overrideWith(
            () => _PendingBootstrapController(),
          ),
        ],
        child: const SafarLineApp(),
      ),
    );

    await tester.pump();

    final screenWidth = tester.getSize(find.byType(Scaffold).first).width;
    final logoCenter =
        tester.getCenter(find.byIcon(Icons.directions_bus_rounded));
    final titleCenter = tester.getCenter(find.text('SafarLine'));
    final spinnerCenter =
        tester.getCenter(find.byType(CircularProgressIndicator));

    expect(logoCenter.dx, closeTo(screenWidth / 2, 0.5));
    expect(titleCenter.dx, closeTo(screenWidth / 2, 0.5));
    expect(spinnerCenter.dx, closeTo(screenWidth / 2, 0.5));
  });
}

class _PendingBootstrapController extends BootstrapController {
  @override
  Future<BootstrapOutcome> build() =>
      Completer<BootstrapOutcome>().future;
}
