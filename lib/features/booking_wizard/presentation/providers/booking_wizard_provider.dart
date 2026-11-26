import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/booking_wizard/data/datasources/booking_wizard_local_datasource.dart';
import 'package:bus_app/features/booking_wizard/data/datasources/booking_wizard_remote_datasource.dart';
import 'package:bus_app/features/booking_wizard/data/models/seat_lock_model.dart';
import 'package:bus_app/features/booking_wizard/data/repositories/booking_wizard_repository_impl.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_lock.dart';
import 'package:bus_app/features/booking_wizard/domain/repositories/booking_wizard_repository.dart';
import 'package:bus_app/features/booking_wizard/domain/usecases/booking_wizard_usecases.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';

// -----------------------------------------------------------------------------
// Dependency Injection Providers
// -----------------------------------------------------------------------------

final bookingWizardRemoteDataSourceProvider =
    Provider<BookingWizardRemoteDataSource>(
  (ref) => BookingWizardRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final bookingWizardLocalDataSourceProvider =
    Provider<BookingWizardLocalDataSource>(
  (ref) => BookingWizardLocalDataSourceImpl(
    ref.watch(preferencesServiceProvider),
  ),
);

final bookingWizardRepositoryProvider = Provider<BookingWizardRepository>(
  (ref) => BookingWizardRepositoryImpl(
    ref.watch(bookingWizardRemoteDataSourceProvider),
  ),
);

final getSeatMapUseCaseProvider = Provider<GetSeatMapUseCase>(
  (ref) => GetSeatMapUseCase(ref.watch(bookingWizardRepositoryProvider)),
);

final lockSeatsUseCaseProvider = Provider<LockSeatsUseCase>(
  (ref) => LockSeatsUseCase(ref.watch(bookingWizardRepositoryProvider)),
);

final unlockSeatsUseCaseProvider = Provider<UnlockSeatsUseCase>(
  (ref) => UnlockSeatsUseCase(ref.watch(bookingWizardRepositoryProvider)),
);

final getSavedPassengersBriefUseCaseProvider =
    Provider<GetSavedPassengersBriefUseCase>(
  (ref) =>
      GetSavedPassengersBriefUseCase(ref.watch(bookingWizardRepositoryProvider)),
);

final validateCouponUseCaseProvider = Provider<ValidateCouponUseCase>(
  (ref) => ValidateCouponUseCase(ref.watch(bookingWizardRepositoryProvider)),
);

final createBookingUseCaseProvider = Provider<CreateBookingUseCase>(
  (ref) => CreateBookingUseCase(ref.watch(bookingWizardRepositoryProvider)),
);

// -----------------------------------------------------------------------------
// Persistent Booking Wizard State (Steps 1 -> 3)
// -----------------------------------------------------------------------------

class BookingWizardState extends Equatable {
  const BookingWizardState({
    this.trip,
    this.activeGender = 'MALE',
    this.selectedSeatIds = const [],
    this.seatGenders = const {},
    this.seatLock,
    this.createdBooking,
  });

  final TripSummary? trip;
  final String activeGender;
  final List<String> selectedSeatIds;
  final Map<String, String> seatGenders;
  final SeatLock? seatLock;
  final BookingCreated? createdBooking;

  BookingWizardState copyWith({
    TripSummary? trip,
    bool clearTrip = false,
    String? activeGender,
    List<String>? selectedSeatIds,
    Map<String, String>? seatGenders,
    SeatLock? seatLock,
    bool clearSeatLock = false,
    BookingCreated? createdBooking,
    bool clearCreatedBooking = false,
  }) {
    return BookingWizardState(
      trip: clearTrip ? null : (trip ?? this.trip),
      activeGender: activeGender ?? this.activeGender,
      selectedSeatIds: selectedSeatIds ?? this.selectedSeatIds,
      seatGenders: seatGenders ?? this.seatGenders,
      seatLock: clearSeatLock ? null : (seatLock ?? this.seatLock),
      createdBooking: clearCreatedBooking
          ? null
          : (createdBooking ?? this.createdBooking),
    );
  }

  @override
  List<Object?> get props => [
        trip,
        activeGender,
        selectedSeatIds,
        seatGenders,
        seatLock,
        createdBooking,
      ];
}

final bookingWizardProvider =
    NotifierProvider<BookingWizardNotifier, BookingWizardState>(
  BookingWizardNotifier.new,
);

class BookingWizardNotifier extends Notifier<BookingWizardState> {
  @override
  BookingWizardState build() {
    ref.listen<AuthSessionState>(authSessionProvider, (prev, next) {
      if (prev?.isAuthenticated == true && !next.isAuthenticated) {
        unawaited(resetAll());
      }
    });

    final snapshot = ref.read(bookingWizardLocalDataSourceProvider).loadSnapshot();
    final userGender = ref.read(authSessionProvider).user?.gender;
    final defaultGender = _normalizeGender(userGender) ?? 'MALE';

    if (snapshot != null) {
      return BookingWizardState(
        trip: snapshot.trip,
        activeGender: snapshot.activeGender.isNotEmpty
            ? snapshot.activeGender
            : defaultGender,
        selectedSeatIds: snapshot.selectedSeatIds,
        seatGenders: snapshot.seatGenders,
        seatLock: snapshot.seatLock,
      );
    }
    return BookingWizardState(activeGender: defaultGender);
  }

  static String? _normalizeGender(String? g) {
    final upper = g?.trim().toUpperCase();
    if (upper == 'MALE' || upper == 'FEMALE' || upper == 'OTHER') {
      return upper;
    }
    return null;
  }

  void startForTrip(TripSummary trip) {
    if (state.trip?.tripId == trip.tripId &&
        state.trip?.fromStopId == trip.fromStopId &&
        state.trip?.toStopId == trip.toStopId) {
      return;
    }
    final userGender = ref.read(authSessionProvider).user?.gender;
    final defaultGender = _normalizeGender(userGender) ?? 'MALE';
    state = BookingWizardState(
      trip: trip,
      activeGender: defaultGender,
    );
    _persist();
  }

  void setActiveGender(String gender) {
    state = state.copyWith(activeGender: gender.toUpperCase());
    _persist();
  }

  void setSelection({
    required List<String> selectedSeatIds,
    required Map<String, String> seatGenders,
  }) {
    state = state.copyWith(
      selectedSeatIds: List.unmodifiable(selectedSeatIds),
      seatGenders: Map.unmodifiable(seatGenders),
    );
    _persist();
  }

  void clearSelection() {
    state = state.copyWith(
      selectedSeatIds: const [],
      seatGenders: const {},
    );
    _persist();
  }

  void setSeatLock(SeatLock lock) {
    state = state.copyWith(seatLock: lock);
    _persist();
  }

  void resumeFromActiveLock(ActiveLockSummary summary) {
    final lock = SeatLockModel(
      lockToken: summary.lockToken,
      lockedUntilUtc: summary.lockedUntilUtc,
      expiresInSeconds: 0,
      tripId: summary.tripId,
      fromStopId: summary.fromStopId,
      toStopId: summary.toStopId,
      routeLabel: summary.routeLabel,
      lockedSeats: summary.seatNumbers
          .map(
            (s) => LockedSeatModel(
              seatId: s,
              seatNumber: s,
              deck: 1,
              row: 1,
              column: 1,
              seatType: 'STANDARD',
              isLadiesOnly: false,
              fare: 0,
            ),
          )
          .toList(growable: false),
    );
    state = state.copyWith(seatLock: lock);
    _persist();
  }

  void clearSeatLockOnly() {
    state = state.copyWith(clearSeatLock: true);
    _persist();
  }

  void setCreatedBooking(BookingCreated booking) {
    state = state.copyWith(createdBooking: booking, clearSeatLock: true);
    _persist();
  }

  Future<void> resetAll() async {
    state = const BookingWizardState();
    await ref.read(bookingWizardLocalDataSourceProvider).clearSnapshot();
  }

  void _persist() {
    final lock = state.seatLock;
    final lockModel = lock == null
        ? null
        : (lock is SeatLockModel
            ? lock
            : SeatLockModel(
                lockToken: lock.lockToken,
                lockedUntilUtc: lock.lockedUntilUtc,
                expiresInSeconds: lock.expiresInSeconds,
                tripId: lock.tripId,
                fromStopId: lock.fromStopId,
                toStopId: lock.toStopId,
                routeLabel: lock.routeLabel,
                lockedSeats: lock.lockedSeats,
              ));

    ref.read(bookingWizardLocalDataSourceProvider).saveSnapshot(
          trip: state.trip,
          selectedSeatIds: state.selectedSeatIds,
          seatGenders: state.seatGenders,
          activeGender: state.activeGender,
          seatLock: lockModel,
        );
  }
}
