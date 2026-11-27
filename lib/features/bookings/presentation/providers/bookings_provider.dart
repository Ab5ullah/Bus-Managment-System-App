import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/core/network/server_clock.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/bookings/data/datasources/bookings_local_datasource.dart';
import 'package:bus_app/features/bookings/data/datasources/bookings_remote_datasource.dart';
import 'package:bus_app/features/bookings/data/repositories/bookings_repository_impl.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';
import 'package:bus_app/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:bus_app/features/bookings/domain/usecases/bookings_usecases.dart';

// -----------------------------------------------------------------------------
// Dependency Injection Providers
// -----------------------------------------------------------------------------

final bookingsRemoteDataSourceProvider = Provider<BookingsRemoteDataSource>(
  (ref) => BookingsRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final bookingsLocalDataSourceProvider = Provider<BookingsLocalDataSource>(
  (ref) => BookingsLocalDataSourceImpl(ref.watch(preferencesServiceProvider)),
);

final bookingsRepositoryProvider = Provider<BookingsRepository>(
  (ref) => BookingsRepositoryImpl(
    ref.watch(bookingsRemoteDataSourceProvider),
    ref.watch(bookingsLocalDataSourceProvider),
  ),
);

final getMyBookingsUseCaseProvider = Provider<GetMyBookingsUseCase>(
  (ref) => GetMyBookingsUseCase(ref.watch(bookingsRepositoryProvider)),
);

final getBookingDetailUseCaseProvider = Provider<GetBookingDetailUseCase>(
  (ref) => GetBookingDetailUseCase(ref.watch(bookingsRepositoryProvider)),
);

final getCachedBookingsUseCaseProvider = Provider<GetCachedBookingsUseCase>(
  (ref) => GetCachedBookingsUseCase(ref.watch(bookingsRepositoryProvider)),
);

final getCachedBookingDetailUseCaseProvider =
    Provider<GetCachedBookingDetailUseCase>(
  (ref) => GetCachedBookingDetailUseCase(ref.watch(bookingsRepositoryProvider)),
);

// -----------------------------------------------------------------------------
// My Bookings Controller (SCR-040)
// -----------------------------------------------------------------------------

class MyBookingsState extends Equatable {
  const MyBookingsState({
    this.bookings = const [],
    this.activeTab = BookingListTab.all,
    this.page = 1,
    this.hasNext = false,
    this.isLoadingInitial = false,
    this.isLoadingMore = false,
    this.isShowingCached = false,
    this.errorMessage,
    this.hasLoadedOnce = false,
  });

  final List<BookingSummary> bookings;
  final BookingListTab activeTab;
  final int page;
  final bool hasNext;
  final bool isLoadingInitial;
  final bool isLoadingMore;
  final bool isShowingCached;
  final String? errorMessage;
  final bool hasLoadedOnce;

  List<BookingSummary> filteredBookings(DateTime nowUtc) {
    if (activeTab == BookingListTab.all) return bookings;
    return bookings
        .where((b) => b.matchesTab(activeTab, nowUtc))
        .toList(growable: false);
  }

  MyBookingsState copyWith({
    List<BookingSummary>? bookings,
    BookingListTab? activeTab,
    int? page,
    bool? hasNext,
    bool? isLoadingInitial,
    bool? isLoadingMore,
    bool? isShowingCached,
    String? errorMessage,
    bool clearError = false,
    bool? hasLoadedOnce,
  }) {
    return MyBookingsState(
      bookings: bookings ?? this.bookings,
      activeTab: activeTab ?? this.activeTab,
      page: page ?? this.page,
      hasNext: hasNext ?? this.hasNext,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isShowingCached: isShowingCached ?? this.isShowingCached,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      hasLoadedOnce: hasLoadedOnce ?? this.hasLoadedOnce,
    );
  }

  @override
  List<Object?> get props => [
        bookings,
        activeTab,
        page,
        hasNext,
        isLoadingInitial,
        isLoadingMore,
        isShowingCached,
        errorMessage,
        hasLoadedOnce,
      ];
}

final myBookingsProvider =
    NotifierProvider<MyBookingsNotifier, MyBookingsState>(
  MyBookingsNotifier.new,
);

class MyBookingsNotifier extends Notifier<MyBookingsState> {
  @override
  MyBookingsState build() {
    ref.listen<bool>(isOnlineProvider, (prev, next) {
      if (prev == false && next == true) {
        Future.microtask(() => loadInitial(l10n: null));
      }
    });
    ref.listen<AuthSessionState>(authSessionProvider, (prev, next) {
      if (!next.isAuthenticated) {
        state = const MyBookingsState();
      } else if (prev?.isAuthenticated != true && next.isAuthenticated) {
        Future.microtask(() => loadInitial(l10n: null));
      }
    });

    final auth = ref.read(authSessionProvider);
    if (auth.isAuthenticated) {
      Future.microtask(() => loadInitial(l10n: null));
      return const MyBookingsState(isLoadingInitial: true);
    }
    return const MyBookingsState();
  }

  void setTab(BookingListTab tab) {
    state = state.copyWith(activeTab: tab);
    if (state.bookings
            .where(
              (b) =>
                  b.matchesTab(tab, ref.read(serverClockProvider).nowUtc()),
            )
            .isEmpty &&
        state.hasNext &&
        !state.isLoadingMore &&
        !state.isLoadingInitial) {
      loadNextPage();
    }
  }

  Future<void> loadInitial({AppLocalizations? l10n}) async {
    if (!ref.read(authSessionProvider).isAuthenticated) {
      state = const MyBookingsState();
      return;
    }

    state = state.copyWith(
      isLoadingInitial: true,
      clearError: true,
      isShowingCached: false,
    );

    final res = await ref.read(getMyBookingsUseCaseProvider).call(
          page: 1,
          pageSize: AppConstants.defaultPageSize,
        );

    await res.when(
      success: (paginated) async {
        state = state.copyWith(
          bookings: paginated.bookings,
          page: paginated.page,
          hasNext: paginated.hasNext,
          isLoadingInitial: false,
          isShowingCached: false,
          clearError: true,
          hasLoadedOnce: true,
        );
      },
      failure: (failure) async {
        final isOfflineErr =
            failure is NetworkFailure || failure is TimeoutFailure;
        if (isOfflineErr) {
          final cached = await ref.read(getCachedBookingsUseCaseProvider).call();
          if (cached.isNotEmpty) {
            state = state.copyWith(
              bookings: cached,
              page: 1,
              hasNext: false,
              isLoadingInitial: false,
              isShowingCached: true,
              clearError: true,
              hasLoadedOnce: true,
            );
            return;
          }
        }
        final msg = l10n != null
            ? ErrorMessageMapper.resolve(failure, l10n)
            : (failure.message.isNotEmpty
                ? failure.message
                : 'Couldn\'t load bookings.');
        state = state.copyWith(
          isLoadingInitial: false,
          errorMessage: msg,
          hasLoadedOnce: true,
        );
      },
    );
  }

  Future<void> refresh({AppLocalizations? l10n}) => loadInitial(l10n: l10n);

  Future<void> loadNextPage() async {
    if (state.isLoadingInitial || state.isLoadingMore || !state.hasNext) {
      return;
    }

    state = state.copyWith(isLoadingMore: true);
    final nextPage = state.page + 1;

    final res = await ref.read(getMyBookingsUseCaseProvider).call(
          page: nextPage,
          pageSize: AppConstants.defaultPageSize,
        );

    res.when(
      success: (paginated) {
        final existingPnrs = state.bookings.map((b) => b.pnr).toSet();
        final combined = [
          ...state.bookings,
          ...paginated.bookings.where((b) => !existingPnrs.contains(b.pnr)),
        ];
        state = state.copyWith(
          bookings: combined,
          page: paginated.page,
          hasNext: paginated.hasNext,
          isLoadingMore: false,
        );
      },
      failure: (_) {
        state = state.copyWith(isLoadingMore: false);
      },
    );
  }
}
