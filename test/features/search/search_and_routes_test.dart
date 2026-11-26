import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/features/routes/data/datasources/routes_local_datasource.dart';
import 'package:bus_app/features/routes/data/datasources/routes_remote_datasource.dart';
import 'package:bus_app/features/routes/data/models/route_model.dart';
import 'package:bus_app/features/routes/data/models/terminal_model.dart';
import 'package:bus_app/features/routes/data/repositories/routes_repository_impl.dart';
import 'package:bus_app/features/routes/domain/entities/route_detail.dart';
import 'package:bus_app/features/routes/domain/entities/route_summary.dart';
import 'package:bus_app/features/routes/domain/entities/terminal.dart';
import 'package:bus_app/features/routes/domain/repositories/routes_repository.dart';
import 'package:bus_app/features/routes/presentation/providers/routes_provider.dart';
import 'package:bus_app/features/routes/presentation/screens/routes_screen.dart';
import 'package:bus_app/features/search/data/models/active_lock_summary_model.dart';
import 'package:bus_app/features/search/data/models/popular_route_model.dart';
import 'package:bus_app/features/search/data/models/trip_summary_model.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/domain/entities/popular_route.dart';
import 'package:bus_app/features/search/domain/entities/search_enums.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/domain/repositories/search_repository.dart';
import 'package:bus_app/features/search/presentation/providers/search_provider.dart';
import 'package:bus_app/features/search/presentation/screens/home_screen.dart';
import 'package:bus_app/features/search/presentation/screens/location_picker_screen.dart';
import 'package:bus_app/features/search/presentation/screens/search_results_screen.dart';

class _StubSearchRepo implements SearchRepository {
  List<PopularRoute> popularRoutes = const [
    PopularRoute(
      origin: 'Lahore',
      destination: 'Islamabad',
      upcomingTrips: 5,
    ),
  ];
  List<TripSummary> trips = [
    TripSummary(
      tripId: 'trip-1',
      fromStopId: 'stop-1',
      toStopId: 'stop-2',
      originCity: 'Lahore',
      destinationCity: 'Islamabad',
      departureTimeUtc: DateTime.utc(2026, 11, 28, 4, 0),
      arrivalTimeUtc: DateTime.utc(2026, 11, 28, 8, 20),
      durationText: '4h 20m',
      busType: 'STANDARD_AC',
      busRegistration: 'LEA-6213',
      availableSeats: 37,
      fare: 2500,
    ),
  ];
  SearchTripsQuery? lastQuery;
  final List<String> recents = [];

  @override
  Future<void> addRecentLocation(String label) async {
    recents.insert(0, label);
  }

  @override
  Future<Result<ActiveLockSummary?>> getActiveLock() async =>
      const Result.success(null);

  @override
  Future<Result<List<PopularRoute>>> getPopularRoutes() async =>
      Result.success(popularRoutes);

  @override
  List<String> getRecentLocations() => recents;

  @override
  Future<Result<TripSearchPage>> searchTrips(SearchTripsQuery query) async {
    lastQuery = query;
    return Result.success(
      TripSearchPage(
        trips: trips,
        totalResults: trips.length,
        page: query.page,
        hasMore: false,
      ),
    );
  }
}

class _StubRoutesRepo implements RoutesRepository {
  @override
  Future<Result<RouteDetail>> getRouteDetail(String routeId) async {
    return const Result.success(
      RouteDetail(
        id: 'r1',
        code: 'LHR-ISB',
        name: 'Lahore to Islamabad M2',
        distanceKm: 375,
        stops: [
          RouteStop(
            id: 's1',
            sequence: 1,
            terminalName: 'Kalma Chowk Terminal',
            terminalCode: 'LHR-01',
            city: 'Lahore',
          ),
          RouteStop(
            id: 's2',
            sequence: 2,
            terminalName: 'Faizabad Terminal',
            terminalCode: 'ISB-01',
            city: 'Islamabad',
          ),
        ],
      ),
    );
  }

  @override
  Future<Result<List<RouteSummary>>> getRoutes({
    int page = 1,
    int pageSize = 50,
  }) async {
    return const Result.success([
      RouteSummary(
        id: 'r1',
        code: 'LHR-ISB',
        name: 'Lahore to Islamabad M2',
        distanceKm: 375,
        stopsCount: 2,
      ),
    ]);
  }

  @override
  Future<Result<List<Terminal>>> getTerminals({
    int page = 1,
    int pageSize = 50,
    String? search,
  }) async {
    return const Result.success([
      Terminal(
        id: 't1',
        name: 'Kalma Chowk Terminal',
        code: 'LHR-01',
        city: 'Lahore',
        address: 'Main Boulevard',
      ),
      Terminal(
        id: 't2',
        name: 'Faizabad Terminal',
        code: 'ISB-01',
        city: 'Islamabad',
        address: 'Murree Road',
      ),
    ]);
  }
}

class _FakeRoutesRemote implements RoutesRemoteDataSource {
  bool throwOffline = false;

  @override
  Future<RouteDetailModel> getRouteDetail(String routeId) async =>
      throw UnimplementedError();

  @override
  Future<List<RouteSummaryModel>> getRoutes({
    required int page,
    required int pageSize,
  }) async {
    if (throwOffline) throw const NetworkException();
    return const [
      RouteSummaryModel(
        id: 'r1',
        code: 'LHR-ISB',
        name: 'Lahore to Islamabad M2',
        distanceKm: 375,
        stopsCount: 2,
      ),
    ];
  }

  @override
  Future<List<TerminalModel>> getTerminals({
    required int page,
    required int pageSize,
    String? search,
  }) async =>
      const [];
}

class _FakeRoutesLocal implements RoutesLocalDataSource {
  List<RouteSummaryModel>? cachedRoutes;
  List<TerminalModel>? cachedTerminals;

  @override
  Future<void> cacheRoutes(List<RouteSummaryModel> routes) async {
    cachedRoutes = routes;
  }

  @override
  Future<void> cacheTerminals(List<TerminalModel> terminals) async {
    cachedTerminals = terminals;
  }

  @override
  List<RouteSummaryModel>? getCachedRoutes() => cachedRoutes;

  @override
  List<TerminalModel>? getCachedTerminals() => cachedTerminals;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Module 3 DTOs and offline repository fallback', () {
    test('parses TripSummaryModel, PopularRouteModel, ActiveLockSummaryModel',
        () {
      final trip = TripSummaryModel.fromJson({
        'id': 't-100',
        'departure_time': '2026-11-28T04:00:00Z',
        'arrival_time': '2026-11-28T08:20:00Z',
        'duration_minutes': 260,
        'bus_type': 'EXECUTIVE',
        'bus_registration': 'LEA-6213',
        'available_seats': 12,
        'fare': '3200.00',
        'segment_details': {
          'from_stop_id': 'fs-1',
          'to_stop_id': 'ts-2',
          'origin_city': 'Lahore',
          'destination_city': 'Islamabad',
        },
      });
      expect(trip.tripId, 't-100');
      expect(trip.durationText, '4h 20m');
      expect(trip.fare, 3200);
      expect(trip.originCity, 'Lahore');

      final nestedTrip = TripSummaryModel.fromJson({
        'trip_id': 'b49d0165-ecab-4f72-adab-274c9f9db5df',
        'origin': {
          'terminal_id': '4e615ef7-bbb9-41ac-974d-b3a319c34338',
          'terminal_name': 'Bus Stand Lahore',
          'city': 'Lahore',
          'departure_time': '2026-11-26T09:00:00+00:00',
        },
        'destination': {
          'terminal_id': '6b7da17a-3847-4f41-b0dc-9db44e239232',
          'terminal_name': 'Faizabad',
          'city': 'Islamabad',
          'arrival_time': '2026-11-26T13:20:00+00:00',
        },
        'segment_details': {
          'from_stop_id': 'ac50f585-c051-412e-9567-b7f2037c887f',
          'to_stop_id': '76fb80fb-ec21-4fb5-91c1-7094ea332d4e',
          'duration_minutes': 260,
        },
        'bus': {
          'registration_number': 'LEA-6213',
          'bus_type': 'STANDARD_AC',
        },
        'fare': {'amount': '2500.00', 'currency': 'PKR'},
        'availability': {'available_seats': 36, 'is_sold_out': false},
      });
      expect(nestedTrip.originCity, 'Lahore');
      expect(nestedTrip.originTerminalName, 'Bus Stand Lahore');
      expect(nestedTrip.destinationCity, 'Islamabad');
      expect(nestedTrip.destinationTerminalName, 'Faizabad');
      expect(nestedTrip.busRegistration, 'LEA-6213');
      expect(nestedTrip.fare, 2500);
      expect(nestedTrip.availableSeats, 36);
      expect(nestedTrip.isSoldOut, isFalse);

      final popular = PopularRouteModel.fromJson({
        'route_id': '85605dbe-240e-4779-b0c9-3ef725b204b8',
        'code': 'LHR-ISB',
        'name': 'Lahore to Islamabad via M2 Motorway',
        'origin_city': 'Lahore',
        'destination_city': 'Islamabad',
        'distance_km': '380.00',
        'duration_minutes': 260,
      });
      expect(popular.code, 'LHR-ISB');
      expect(popular.origin, 'Lahore');
      expect(popular.destination, 'Islamabad');
      expect(popular.upcomingTrips, isNull);
      expect(popular.metaSummary, '380 km · 4h 20m');

      final lock = ActiveLockSummaryModel.tryFromJson({
        'lock_token': 'tok-1',
        'locked_until': '2026-11-28T10:00:00Z',
        'trip_id': 't-100',
        'from_stop': 'fs-1',
        'to_stop': 'ts-2',
        'locked_seats': [
          {'seat_number': '3A'},
          {'seat_number': '3B'},
        ],
      });
      expect(lock?.seatsDisplay, '3A, 3B');
      expect(
        ActiveLockSummaryModel.tryFromJson({'has_active_lock': false}),
        isNull,
      );
    });

    test('RoutesRepositoryImpl caches routes and serves cache when offline',
        () async {
      final remote = _FakeRoutesRemote();
      final local = _FakeRoutesLocal();
      final repo = RoutesRepositoryImpl(
        remoteDataSource: remote,
        localDataSource: local,
      );

      final onlineRes = await repo.getRoutes();
      expect(onlineRes.isSuccess, isTrue);
      expect(local.cachedRoutes, hasLength(1));

      remote.throwOffline = true;
      final offlineRes = await repo.getRoutes();
      expect(offlineRes.isSuccess, isTrue);
      expect(offlineRes.dataOrNull?.first.code, 'LHR-ISB');
    });
  });

  group('Module 3 Search & Routes Screens', () {
    testWidgets(
        'Home validates From/To, picks locations, searches, and applies filters',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final searchRepo = _StubSearchRepo();
      final routesRepo = _StubRoutesRepo();

      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const HomeScreen(),
          ),
          GoRoute(
            path: AppRoutes.locationPicker,
            builder: (_, _) => const LocationPickerScreen(),
          ),
          GoRoute(
            path: AppRoutes.searchResults,
            builder: (_, state) => SearchResultsScreen(
              initialQuery: state.extra as SearchTripsQuery,
            ),
          ),
          GoRoute(
            path: AppRoutes.seatSelection,
            builder: (_, _) =>
                const Scaffold(body: Center(child: Text('SEAT_MAP_STUB'))),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            searchRepositoryProvider.overrideWithValue(searchRepo),
            routesRepositoryProvider.overrideWithValue(routesRepo),
            connectivityStreamProvider.overrideWith((ref) => Stream.value(true)),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            localizationsDelegates: const [AppLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Empty origin validation
      await tester.tap(find.text('Search buses'));
      await tester.pump();
      expect(
        find.text("Please select where you're travelling from."),
        findsOneWidget,
      );

      // Pick origin Lahore
      await tester.tap(find.text('Select origin'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kalma Chowk Terminal · LHR-01'));
      await tester.pumpAndSettle();

      // Pick destination Islamabad
      await tester.tap(find.text('Select destination'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Faizabad Terminal · ISB-01'));
      await tester.pumpAndSettle();

      // Search buses -> SearchResultsScreen
      await tester.tap(find.text('Search buses'));
      await tester.pumpAndSettle();

      expect(find.text('1 trip found'), findsOneWidget);
      expect(find.text('PKR 2,500'), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text('37 seats left'), findsOneWidget);
      expect(searchRepo.lastQuery?.origin, 'LHR-01');
      expect(searchRepo.lastQuery?.destination, 'ISB-01');

      // Open SCR-023 Filters sheet, choose Lowest price, and Apply
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lowest price'));
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Apply'));
      await tester.pumpAndSettle();

      expect(searchRepo.lastQuery?.sortBy, TripSortBy.priceAsc);

      // Tap Select Seats -> navigates to Seat Map route
      await tester.tap(find.widgetWithText(ElevatedButton, 'Select Seats'));
      await tester.pumpAndSettle();
      expect(find.text('SEAT_MAP_STUB'), findsOneWidget);
    });

    testWidgets('Routes & Terminals screen switches tabs and opens stops sheet',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final routesRepo = _StubRoutesRepo();
      final searchRepo = _StubSearchRepo();

      final router = GoRouter(
        initialLocation: AppRoutes.routes,
        routes: [
          GoRoute(
            path: AppRoutes.routes,
            builder: (_, _) => const RoutesScreen(),
          ),
          GoRoute(
            path: AppRoutes.searchResults,
            builder: (_, state) => SearchResultsScreen(
              initialQuery: state.extra as SearchTripsQuery,
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            routesRepositoryProvider.overrideWithValue(routesRepo),
            searchRepositoryProvider.overrideWithValue(searchRepo),
            connectivityStreamProvider.overrideWith((ref) => Stream.value(true)),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            localizationsDelegates: const [AppLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lahore to Islamabad M2'), findsOneWidget);

      // Switch to Terminals tab
      await tester.tap(find.text('Terminals'));
      await tester.pumpAndSettle();
      expect(find.text('Kalma Chowk Terminal'), findsOneWidget);
      expect(find.text('Faizabad Terminal'), findsOneWidget);

      // Switch back to Routes and tap route card to view stops
      await tester.tap(find.text('Routes').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lahore to Islamabad M2'));
      await tester.pumpAndSettle();

      expect(find.text('Route stops'), findsOneWidget);
      expect(find.text('Search trips'), findsOneWidget);
    });
  });
}
