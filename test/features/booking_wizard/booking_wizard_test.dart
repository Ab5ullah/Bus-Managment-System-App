import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/features/auth/domain/entities/auth_session.dart';
import 'package:bus_app/features/auth/domain/entities/auth_user.dart';
import 'package:bus_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/auth/presentation/screens/login_screen.dart';
import 'package:bus_app/features/booking_wizard/data/models/seat_lock_model.dart';
import 'package:bus_app/features/booking_wizard/data/models/seat_map_model.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_lock.dart';
import 'package:bus_app/features/booking_wizard/domain/repositories/booking_wizard_repository.dart';
import 'package:bus_app/features/booking_wizard/presentation/providers/booking_wizard_provider.dart';
import 'package:bus_app/features/booking_wizard/presentation/screens/passenger_details_screen.dart';
import 'package:bus_app/features/booking_wizard/presentation/screens/seat_selection_screen.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/domain/entities/popular_route.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/domain/repositories/search_repository.dart';
import 'package:bus_app/features/search/presentation/providers/search_provider.dart';

class _StubWizardRepo implements BookingWizardRepository {
  late SeatMapData seatMap;
  Result<SeatLock>? lockResult;
  List<SavedPassengerBrief> savedPassengers = const [
    SavedPassengerBrief(
      id: 'sp-1',
      fullName: 'Sara Khan',
      gender: 'FEMALE',
      age: 26,
      cnicOrId: '35202-1234567-1',
    ),
  ];
  CouponQuote? couponQuote;
  BookingCreated? bookingCreated;
  String? unlockedToken;
  String? lastBookingCoupon;

  @override
  Future<Result<SeatMapData>> getSeatMap({
    required String tripId,
    required String fromStopId,
    required String toStopId,
  }) async =>
      Result.success(seatMap);

  @override
  Future<Result<SeatLock>> lockSeats({
    required String tripId,
    required String fromStopId,
    required String toStopId,
    required List<String> seatIds,
    required Map<String, String> seatGenders,
    required int lockDurationMinutes,
    required List<SeatItem> selectedSeatDetails,
    String routeLabel = '',
  }) async =>
      lockResult!;

  @override
  Future<Result<void>> unlockSeats({required String lockToken}) async {
    unlockedToken = lockToken;
    return const Result.success(null);
  }

  @override
  Future<Result<List<SavedPassengerBrief>>> getSavedPassengers() async =>
      Result.success(savedPassengers);

  @override
  Future<Result<CouponQuote>> validateCoupon({
    required String code,
    required double grossAmount,
    required String passengerPhone,
  }) async {
    if (couponQuote != null) return Result.success(couponQuote!);
    return const Result.failure(
      ServerFailure(message: "This promo code isn't valid."),
    );
  }

  @override
  Future<Result<BookingCreated>> createBooking({
    required String tripId,
    required String lockToken,
    required String fromStopId,
    required String toStopId,
    required String passengerName,
    required String passengerPhone,
    String? passengerEmail,
    String? couponCode,
    required List<PassengerInput> passengers,
    String routeLabel = '',
  }) async {
    lastBookingCoupon = couponCode;
    return Result.success(bookingCreated!);
  }
}

class _StubSearchRepo implements SearchRepository {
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

class _StubAuthRepo implements AuthRepository {
  @override
  Future<void> clearLocalSession() async {}

  @override
  Future<Result<String>> confirmPasswordReset({
    required String identifier,
    required String otpCode,
    required String newPassword,
  }) async =>
      const Result.success('ok');

  @override
  Future<AuthUser?> getStoredUser() async => null;

  @override
  Future<Result<AuthSession>> login({
    required String identifier,
    required String password,
  }) async =>
      const Result.success(
        AuthSession(
          accessToken: 'acc',
          refreshToken: 'ref',
          user: AuthUser(
            id: 'u1',
            fullName: 'Ali Raza',
            phone: '+923001234567',
            role: 'PASSENGER',
            email: 'ali@example.com',
            gender: 'MALE',
          ),
        ),
      );

  @override
  Future<void> logout() async {}

  @override
  Future<Result<AuthUser>> register({
    required String fullName,
    required String phone,
    String? email,
    required String gender,
    required String password,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Result<String>> requestPasswordReset({
    required String identifier,
  }) async =>
      const Result.success('ok');

  @override
  Future<Result<String>> verifyOtp({
    required String identifier,
    required String otpCode,
    String purpose = 'REGISTRATION',
  }) async =>
      const Result.success('ok');

  @override
  Future<Result<int>> resendOtp({
    required String identifier,
    String purpose = 'REGISTRATION',
  }) async =>
      const Result.success(60);
}

TripSummary _sampleTrip() => TripSummary(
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
      availableSeats: 20,
      fare: 2500,
    );

SeatMapData _sampleSeatMap() => SeatMapModel.fromJson(
      {
        'currency': 'PKR',
        'seats': [
          {
            'id': 's1a',
            'seat_number': '1A',
            'row': 1,
            'column': 1,
            'deck': 1,
            'seat_type': 'WINDOW',
            'is_ladies_only': false,
            'status': 'BOOKED',
            'occupied_gender': 'FEMALE',
            'fare': '2500.00',
            'is_available': false,
          },
          {
            'id': 's1b',
            'seat_number': '1B',
            'row': 1,
            'column': 2,
            'deck': 1,
            'seat_type': 'AISLE',
            'is_ladies_only': false,
            'female_adjacent_restricted': true,
            'allowed_genders': ['FEMALE'],
            'status': 'AVAILABLE',
            'fare': '2500.00',
            'is_available': true,
          },
          {
            'id': 's1c',
            'seat_number': '1C',
            'row': 1,
            'column': 3,
            'deck': 1,
            'seat_type': 'AISLE',
            'is_ladies_only': false,
            'status': 'AVAILABLE',
            'fare': '2500.00',
            'is_available': true,
          },
          {
            'id': 's1d',
            'seat_number': '1D',
            'row': 1,
            'column': 4,
            'deck': 1,
            'seat_type': 'WINDOW',
            'is_ladies_only': false,
            'status': 'BLOCKED',
            'fare': '2500.00',
            'is_available': false,
          },
        ],
      },
      tripId: 'trip-1',
      fromStopId: 'stop-1',
      toStopId: 'stop-2',
    );

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Module 4 DTOs', () {
    test('parses SeatMapModel (O-05) and SeatLockModel (O-06) dual formats',
        () {
      final map = _sampleSeatMap();
      expect(map.seats, hasLength(4));
      expect(map.seats[1].isFemaleRestricted, isTrue);
      expect(map.seats[1].isSelectableFor('MALE'), isFalse);
      expect(map.seats[1].isSelectableFor('FEMALE'), isTrue);

      final lockPm = SeatLockModel.fromJson(
        {
          'lock_token': 'tok-pm',
          'locked_until': '2026-11-28T10:00:00Z',
          'seat_ids': ['s1c'],
        },
        tripId: 'trip-1',
        fromStopId: 'stop-1',
        toStopId: 'stop-2',
        seatGenders: const {'s1c': 'MALE'},
        selectedSeats: [map.seats[2]],
      );
      expect(lockPm.lockedSeats.first.seatNumber, '1C');
      expect(lockPm.grossFare, 2500);
    });
  });

  group('Module 4 Seat Selection & Passenger Details Flow', () {
    testWidgets(
        'enforces gender guard, routes guest through Login Gate preserving selection, holds seats, fills companion, applies coupon, and creates booking',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final wizardRepo = _StubWizardRepo()..seatMap = _sampleSeatMap();

      wizardRepo.lockResult = Result.success(
        SeatLock(
          lockToken: 'lock-123',
          lockedUntilUtc: DateTime.now().toUtc().add(const Duration(minutes: 10)),
          expiresInSeconds: 600,
          tripId: 'trip-1',
          fromStopId: 'stop-1',
          toStopId: 'stop-2',
          routeLabel: 'Lahore → Islamabad',
          lockedSeats: const [
            LockedSeat(
              seatId: 's1b',
              seatNumber: '1B',
              deck: 1,
              row: 1,
              column: 2,
              seatType: 'AISLE',
              isLadiesOnly: false,
              femaleAdjacentRestricted: true,
              fare: 2500,
              assignedGender: 'FEMALE',
            ),
          ],
        ),
      );
      wizardRepo.couponQuote = const CouponQuote(
        code: 'EID25',
        discountAmount: 500,
        projectedTaxAmount: 100,
        projectedServiceFee: 50,
        projectedNetPayable: 2150,
      );
      wizardRepo.bookingCreated = BookingCreated(
        id: 'bk-1',
        pnr: 'PK8F3W9X',
        status: 'PENDING',
        totalGrossFare: 2500,
        discountAmount: 500,
        taxAmount: 100,
        serviceFee: 50,
        netAmount: 2150,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(minutes: 10)),
      );

      final router = GoRouter(
        initialLocation: AppRoutes.seatSelection,
        initialExtra: _sampleTrip(),
        routes: [
          GoRoute(
            path: AppRoutes.seatSelection,
            builder: (_, state) => SeatSelectionScreen(
              trip: state.extra is TripSummary ? state.extra as TripSummary : null,
            ),
          ),
          GoRoute(
            path: AppRoutes.login,
            builder: (_, state) => LoginScreen(
              args: state.extra is LoginRouteArgs
                  ? state.extra as LoginRouteArgs
                  : null,
            ),
          ),
          GoRoute(
            path: AppRoutes.passengerDetails,
            builder: (_, _) => const PassengerDetailsScreen(),
          ),
          GoRoute(
            path: AppRoutes.payment,
            builder: (_, state) {
              final b = state.extra as BookingCreated;
              return Scaffold(body: Center(child: Text('PAYMENT:${b.pnr}')));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            bookingWizardRepositoryProvider.overrideWithValue(wizardRepo),
            searchRepositoryProvider.overrideWithValue(_StubSearchRepo()),
            authRepositoryProvider.overrideWithValue(_StubAuthRepo()),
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

      // While activeGender = Male, tapping female-adjacent seat 1B shows tooltip snackbar
      await tester.tap(find.text('1B'));
      await tester.pump();
      expect(
        find.text('Female-Only (adjacent to female passenger)'),
        findsOneWidget,
      );

      // Switch gender toggle to Female and select 1B
      await tester.tap(find.text('Female'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1B'));
      await tester.pumpAndSettle();

      expect(find.text('1 seat selected'), findsOneWidget);
      expect(find.text('PKR 2,500'), findsOneWidget);

      // Tap Hold Seats as Guest -> Login Gate opens with seat-hold banner
      await tester.tap(find.widgetWithText(ElevatedButton, 'Hold Seats (10 min)'));
      await tester.pumpAndSettle();

      expect(
        find.text('Log in to hold your seats and continue booking.'),
        findsOneWidget,
      );

      // Log in -> returns to SeatSelectionScreen with 1B restored
      await tester.enterText(find.byType(TextField).at(0), '+923001234567');
      await tester.enterText(find.byType(TextField).at(1), 'Pass1234');
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
      await tester.pumpAndSettle();

      expect(find.text('Select seats'), findsOneWidget);
      expect(find.text('1 seat selected'), findsOneWidget);

      // Now logged in -> Hold Seats proceeds to SCR-031 Passenger Details
      await tester.tap(find.widgetWithText(ElevatedButton, 'Hold Seats (10 min)'));
      await tester.pumpAndSettle();

      expect(find.text('Passenger details'), findsOneWidget);
      expect(find.text('Seat 1B'), findsOneWidget);
      expect(find.byType(SegmentedButton<String>), findsNothing);
      expect(find.text('Female'), findsOneWidget);

      // Autofill from saved passenger
      await tester.ensureVisible(find.text('Fill from saved passenger'));
      await tester.tap(find.text('Fill from saved passenger'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sara Khan'));
      await tester.pumpAndSettle();

      expect(find.text('Sara Khan'), findsOneWidget);
      expect(find.text('35202-1234567-1'), findsOneWidget);

      // Apply coupon EID25
      final promoField = find.widgetWithText(TextField, 'Promo code');
      await tester.ensureVisible(promoField);
      await tester.enterText(promoField, 'EID25');
      await tester.pump();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Apply'));
      await tester.pumpAndSettle();

      expect(find.text('Code EID25 applied'), findsOneWidget);
      expect(find.text('PKR 2,150'), findsOneWidget);

      // Submit booking -> navigates to Payment stub with PNR PK8F3W9X
      await tester.tap(
        find.widgetWithText(ElevatedButton, 'Confirm & Proceed to Payment'),
      );
      await tester.pumpAndSettle();

      expect(wizardRepo.lastBookingCoupon, 'EID25');
      expect(find.text('PAYMENT:PK8F3W9X'), findsOneWidget);
    });
  });
}
