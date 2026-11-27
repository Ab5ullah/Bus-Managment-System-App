import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/search/data/datasources/search_local_datasource.dart';
import 'package:bus_app/features/search/data/datasources/search_remote_datasource.dart';
import 'package:bus_app/features/search/data/repositories/search_repository_impl.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/domain/entities/popular_route.dart';
import 'package:bus_app/features/search/domain/entities/search_enums.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/domain/repositories/search_repository.dart';
import 'package:bus_app/features/search/domain/usecases/search_usecases.dart';

// -----------------------------------------------------------------------------
// Dependency Injection Providers
// -----------------------------------------------------------------------------

final searchRemoteDataSourceProvider = Provider<SearchRemoteDataSource>(
  (ref) => SearchRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final searchLocalDataSourceProvider = Provider<SearchLocalDataSource>(
  (ref) => SearchLocalDataSourceImpl(ref.watch(preferencesServiceProvider)),
);

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepositoryImpl(
    remoteDataSource: ref.watch(searchRemoteDataSourceProvider),
    localDataSource: ref.watch(searchLocalDataSourceProvider),
  ),
);

final getPopularRoutesUseCaseProvider = Provider<GetPopularRoutesUseCase>(
  (ref) => GetPopularRoutesUseCase(ref.watch(searchRepositoryProvider)),
);

final searchTripsUseCaseProvider = Provider<SearchTripsUseCase>(
  (ref) => SearchTripsUseCase(ref.watch(searchRepositoryProvider)),
);

final getActiveLockUseCaseProvider = Provider<GetActiveLockUseCase>(
  (ref) => GetActiveLockUseCase(ref.watch(searchRepositoryProvider)),
);

// -----------------------------------------------------------------------------
// Home Search Form State (SCR-020)
// -----------------------------------------------------------------------------

class SearchFormState extends Equatable {
  const SearchFormState({
    this.origin,
    this.destination,
    this.date,
    this.busClass,
  });

  final LocationOption? origin;
  final LocationOption? destination;
  final DateTime? date;
  final BusClass? busClass;

  SearchFormState copyWith({
    LocationOption? origin,
    bool clearOrigin = false,
    LocationOption? destination,
    bool clearDestination = false,
    DateTime? date,
    bool clearDate = false,
    BusClass? busClass,
    bool clearBusClass = false,
  }) {
    return SearchFormState(
      origin: clearOrigin ? null : (origin ?? this.origin),
      destination: clearDestination ? null : (destination ?? this.destination),
      date: clearDate ? null : (date ?? this.date),
      busClass: clearBusClass ? null : (busClass ?? this.busClass),
    );
  }

  @override
  List<Object?> get props => [origin, destination, date, busClass];
}

final searchFormProvider =
    NotifierProvider<SearchFormNotifier, SearchFormState>(
  SearchFormNotifier.new,
);

class SearchFormNotifier extends Notifier<SearchFormState> {
  @override
  SearchFormState build() => const SearchFormState();

  void setOrigin(LocationOption value) {
    state = state.copyWith(origin: value);
  }

  void setDestination(LocationOption value) {
    state = state.copyWith(destination: value);
  }

  void swapLocations() {
    state = SearchFormState(
      origin: state.destination,
      destination: state.origin,
      date: state.date,
      busClass: state.busClass,
    );
  }

  void setDate(DateTime? date) {
    state = date == null
        ? state.copyWith(clearDate: true)
        : state.copyWith(date: date);
  }

  void setBusClass(BusClass? busClass) {
    state = busClass == null
        ? state.copyWith(clearBusClass: true)
        : state.copyWith(busClass: busClass);
  }

  void applyPopularRoute(PopularRoute route) {
    state = SearchFormState(
      origin: LocationOption(
        displayName: route.originLabel,
        queryValue: route.origin,
      ),
      destination: LocationOption(
        displayName: route.destinationLabel,
        queryValue: route.destination,
      ),
      date: null,
      busClass: state.busClass,
    );
  }
}

// -----------------------------------------------------------------------------
// Popular Routes & Active Seat Lock (SCR-020)
// -----------------------------------------------------------------------------

final popularRoutesProvider =
    AsyncNotifierProvider<PopularRoutesNotifier, List<PopularRoute>>(
  PopularRoutesNotifier.new,
);

class PopularRoutesNotifier extends AsyncNotifier<List<PopularRoute>> {
  @override
  Future<List<PopularRoute>> build() {
    ref.listen<bool>(isOnlineProvider, (prev, next) {
      if (prev == false && next == true) {
        Future.microtask(refresh);
      }
    });
    return _fetch();
  }

  Future<List<PopularRoute>> _fetch() async {
    final res = await ref.read(getPopularRoutesUseCaseProvider).call();
    return res.when(
      success: (routes) => routes,
      failure: (failure) {
        final l10n = AppLocalizations(ref.read(localeProvider));
        throw Exception(ErrorMessageMapper.resolve(failure, l10n));
      },
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }
}

final activeLockProvider =
    AsyncNotifierProvider<ActiveLockNotifier, ActiveLockSummary?>(
  ActiveLockNotifier.new,
);

class ActiveLockNotifier extends AsyncNotifier<ActiveLockSummary?> {
  @override
  Future<ActiveLockSummary?> build() async {
    ref.listen<bool>(isOnlineProvider, (prev, next) {
      if (prev == false && next == true) {
        Future.microtask(refresh);
      }
    });
    final session = ref.watch(authSessionProvider);
    if (!session.isAuthenticated) return null;
    return _fetch();
  }

  Future<ActiveLockSummary?> _fetch() async {
    final res = await ref.read(getActiveLockUseCaseProvider).call();
    return res.when(
      success: (lock) => lock,
      failure: (_) => null,
    );
  }

  Future<void> refresh() async {
    if (!ref.read(authSessionProvider).isAuthenticated) {
      state = const AsyncData(null);
      return;
    }
    state = await AsyncValue.guard(_fetch);
  }

  void clear() {
    state = const AsyncData(null);
  }
}

// -----------------------------------------------------------------------------
// Paginated Trip Search Results State (SCR-022)
// -----------------------------------------------------------------------------

class TripSearchResultsState extends Equatable {
  const TripSearchResultsState({
    required this.query,
    this.trips = const [],
    this.totalResults = 0,
    this.hasMore = false,
    this.isLoadingInitial = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  final SearchTripsQuery query;
  final List<TripSummary> trips;
  final int totalResults;
  final bool hasMore;
  final bool isLoadingInitial;
  final bool isLoadingMore;
  final String? errorMessage;

  TripSearchResultsState copyWith({
    SearchTripsQuery? query,
    List<TripSummary>? trips,
    int? totalResults,
    bool? hasMore,
    bool? isLoadingInitial,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TripSearchResultsState(
      query: query ?? this.query,
      trips: trips ?? this.trips,
      totalResults: totalResults ?? this.totalResults,
      hasMore: hasMore ?? this.hasMore,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        query,
        trips,
        totalResults,
        hasMore,
        isLoadingInitial,
        isLoadingMore,
        errorMessage,
      ];
}

final tripSearchControllerProvider = NotifierProvider.autoDispose<
    TripSearchController, TripSearchResultsState>(
  TripSearchController.new,
);

class TripSearchController extends Notifier<TripSearchResultsState> {
  @override
  TripSearchResultsState build() => const TripSearchResultsState(
        query: SearchTripsQuery(origin: '', destination: ''),
        isLoadingInitial: true,
      );

  Future<void> load(SearchTripsQuery query) async {
    final firstPageQuery = query.copyWith(page: 1);
    state = TripSearchResultsState(
      query: firstPageQuery,
      isLoadingInitial: true,
    );

    final res = await ref.read(searchTripsUseCaseProvider).call(firstPageQuery);
    res.when(
      success: (page) {
        state = TripSearchResultsState(
          query: firstPageQuery,
          trips: page.trips,
          totalResults: page.totalResults,
          hasMore: page.hasMore,
          isLoadingInitial: false,
        );
      },
      failure: (failure) {
        final l10n = AppLocalizations(ref.read(localeProvider));
        final message = failure is NetworkFailure
            ? l10n.errorOffline
            : l10n.couldntLoadTrips;
        state = TripSearchResultsState(
          query: firstPageQuery,
          isLoadingInitial: false,
          errorMessage: message,
        );
      },
    );
  }

  Future<void> loadNextPage() async {
    if (state.isLoadingInitial || state.isLoadingMore || !state.hasMore) {
      return;
    }

    final nextQuery = state.query.copyWith(page: state.query.page + 1);
    state = state.copyWith(isLoadingMore: true);

    final res = await ref.read(searchTripsUseCaseProvider).call(nextQuery);
    res.when(
      success: (page) {
        state = state.copyWith(
          query: nextQuery,
          trips: [...state.trips, ...page.trips],
          totalResults: page.totalResults,
          hasMore: page.hasMore,
          isLoadingMore: false,
          clearError: true,
        );
      },
      failure: (_) {
        state = state.copyWith(isLoadingMore: false);
      },
    );
  }

  Future<void> refresh() => load(state.query.copyWith(page: 1));
}
