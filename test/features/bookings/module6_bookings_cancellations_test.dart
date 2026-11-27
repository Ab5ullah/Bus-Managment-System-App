import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/features/auth/domain/entities/auth_user.dart';
import 'package:bus_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/bootstrap/presentation/providers/bootstrap_provider.dart';
import 'package:bus_app/features/bookings/data/datasources/bookings_local_datasource.dart';
import 'package:bus_app/features/bookings/data/models/booking_models.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';
import 'package:bus_app/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:bus_app/features/bookings/presentation/providers/bookings_provider.dart';
import 'package:bus_app/features/bookings/presentation/screens/booking_detail_screen.dart';
import 'package:bus_app/features/bookings/presentation/screens/my_bookings_screen.dart';
import 'package:bus_app/features/bookings/presentation/screens/pnr_lookup_screen.dart';
import 'package:bus_app/features/cancellations/data/models/cancellation_models.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';
import 'package:bus_app/features/cancellations/domain/repositories/cancellations_repository.dart';
import 'package:bus_app/features/cancellations/presentation/providers/cancellations_provider.dart';
import 'package:bus_app/features/cancellations/presentation/screens/cancel_booking_screen.dart';
import 'package:bus_app/features/cancellations/presentation/screens/cancel_seats_screen.dart';
import 'package:bus_app/features/cancellations/presentation/screens/refund_history_screen.dart';
import 'package:bus_app/features/tickets/domain/entities/ticket.dart';
import 'package:bus_app/features/tickets/domain/repositories/tickets_repository.dart';
import 'package:bus_app/features/tickets/presentation/providers/tickets_provider.dart';
import 'package:bus_app/features/tickets/presentation/screens/tickets_screen.dart';

class _FixedSessionNotifier extends HasInitialSessionNotifier {
  _FixedSessionNotifier(this._value);
  final bool _value;

  @override
  bool build() => _value;
}

class _FakeAuthRepo implements AuthRepository {
  AuthUser? storedUser;

  @override
  Future<AuthUser?> getStoredUser() async => storedUser;

  @override
  Future<void> clearLocalSession() async {
    storedUser = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBookingsRepo implements BookingsRepository {
  Result<PaginatedBookings>? listResult;
  Result<BookingDetail>? detailResult;
  List<BookingSummary> cachedList = const [];
  BookingDetail? cachedDetail;

  @override
  Future<Result<PaginatedBookings>> getMyBookings({
    int page = 1,
    int pageSize = 10,
  }) async =>
      listResult!;

  @override
  Future<Result<BookingDetail>> getBookingDetail(String pnr) async =>
      detailResult!;

  @override
  Future<List<BookingSummary>> getCachedBookings() async => cachedList;

  @override
  Future<BookingDetail?> getCachedBookingDetail(String pnr) async =>
      cachedDetail;
}

class _FakeTicketsRepo implements TicketsRepository {
  Result<List<Ticket>> ticketsResult = const Result.success([]);
  List<Ticket> cached = const [];

  @override
  Future<Result<List<Ticket>>> getTicketsByBooking(String pnr) async =>
      ticketsResult;

  @override
  Future<Result<Uint8List>> downloadTicketPdf(String ticketNumber) async =>
      Result.success(Uint8List.fromList([1, 2, 3]));

  @override
  Future<List<Ticket>> getCachedTickets(String pnr) async => cached;
}

class _FakeCancellationsRepo implements CancellationsRepository {
  Result<List<CancellationPolicyTier>> policiesResult = const Result.success([
    CancellationPolicyTier(
      id: 'pol-1',
      name: 'Advance Cancellation (>24h)',
      refundPercentage: 90,
      description: 'Full fare less 10% cancellation fee.',
    ),
    CancellationPolicyTier(
      id: 'pol-2',
      name: 'Late Cancellation (<6h)',
      refundPercentage: 0,
      description: 'Non-refundable inside 6 hours before departure.',
    ),
  ]);

  Result<RefundEstimate>? estimateResult;
  Result<CancellationResult>? cancelBookingResult;
  Result<CancellationResult>? cancelSeatsResult;
  Result<List<RefundRecord>> refundHistoryResult = const Result.success([]);

  List<String>? lastEstimateSeatIds;
  String? lastWholeCancelPnr;
  String? lastWholeCancelReason;
  List<String>? lastCancelledSeatIds;

  @override
  Future<Result<List<CancellationPolicyTier>>> getPolicies() async =>
      policiesResult;

  @override
  Future<Result<RefundEstimate>> estimateRefund({
    required String pnr,
    List<String> seatIds = const [],
  }) async {
    lastEstimateSeatIds = seatIds;
    return estimateResult!;
  }

  @override
  Future<Result<CancellationResult>> cancelBooking({
    required String pnr,
    String reason = '',
  }) async {
    lastWholeCancelPnr = pnr;
    lastWholeCancelReason = reason;
    return cancelBookingResult!;
  }

  @override
  Future<Result<CancellationResult>> cancelSeats({
    required String pnr,
    required List<String> seatIds,
    String reason = '',
  }) async {
    lastCancelledSeatIds = seatIds;
    return cancelSeatsResult!;
  }

  @override
  Future<Result<List<RefundRecord>>> getRefundHistory(String pnr) async =>
      refundHistoryResult;
}

class _SpyBrightnessController implements QrScreenBrightnessController {
  bool setMaxCalled = false;
  bool restoreCalled = false;

  @override
  Future<void> setMaxBrightness() async {
    setMaxCalled = true;
  }

  @override
  Future<void> restoreBrightness() async {
    restoreCalled = true;
  }
}

BookingDetail _sampleDetail({
  String status = 'CONFIRMED',
  int seatCount = 2,
  int hoursUntilDeparture = 48,
}) {
  final dep = hoursUntilDeparture >= 0
      ? DateTime.now().toUtc().add(Duration(hours: hoursUntilDeparture))
      : DateTime.now().toUtc().subtract(Duration(hours: -hoursUntilDeparture));

  final seats = List.generate(
    seatCount,
    (i) => BookingSeatDetail(
      seatId: 'seat-${i + 1}',
      seatNumber: '1${String.fromCharCode(65 + i)}',
      passengerName: i == 0 ? 'Ali Khan' : 'Sara Khan',
      passengerGender: i == 0 ? 'MALE' : 'FEMALE',
      status: 'ACTIVE',
      fare: 1250,
      ticketNumber: 'TKT-PK8F3W9X-0${i + 1}',
    ),
  );

  return BookingDetail(
    id: 'bk-1',
    pnr: 'PK8F3W9X',
    status: status,
    totalGrossFare: 2500,
    discountAmount: 0,
    taxAmount: 100,
    serviceFee: 50,
    netAmount: 2650,
    routeName: 'Lahore to Islamabad M2',
    originCity: 'Lahore',
    originTerminal: 'Bus Stand Lahore',
    destinationCity: 'Islamabad',
    destinationTerminal: 'Faizabad',
    departureTimeUtc: dep,
    busType: 'EXECUTIVE',
    busRegistration: 'LEA-6213',
    seats: seats,
    paymentMethod: 'STRIPE',
    paymentStatus: status == 'PENDING' ? 'PENDING' : 'SUCCESS',
    expiresAtUtc: DateTime.now().toUtc().add(const Duration(minutes: 9)),
    createdAtUtc: DateTime.now().toUtc().subtract(const Duration(hours: 1)),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Module 6 DTO & Cache Tests', () {
    test('BookingSummaryModel parses DRF pagination & classifies tabs', () {
      final futureDep =
          DateTime.now().toUtc().add(const Duration(days: 2)).toIso8601String();
      final pastDep = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 2))
          .toIso8601String();

      final paginated = BookingSummaryModel.parsePaginated({
        'count': 12,
        'next': 'https://api.example.com/api/bookings/?page=2',
        'results': [
          {
            'id': '1',
            'pnr': 'PK111111',
            'status': 'CONFIRMED',
            'net_amount': '2500.00',
            'origin': {'city': 'Lahore', 'departure_time': futureDep},
            'destination': {'city': 'Islamabad'},
            'seats': [
              {'seat_number': '1A'},
            ],
          },
          {
            'id': '2',
            'pnr': 'PK222222',
            'status': 'CONFIRMED',
            'net_amount': '1800.00',
            'departure_time': pastDep,
            'origin_city': 'Multan',
            'destination_city': 'Lahore',
          },
          {
            'id': '3',
            'pnr': 'PK333333',
            'status': 'CANCELLED',
            'net_amount': '2200.00',
          },
        ],
      }, requestedPage: 1);

      expect(paginated.hasNext, isTrue);
      expect(paginated.bookings.length, 3);
      final nowUtc = DateTime.now().toUtc();
      expect(paginated.bookings[0].matchesTab(BookingListTab.upcoming, nowUtc),
          isTrue);
      expect(
          paginated.bookings[1].matchesTab(BookingListTab.past, nowUtc), isTrue);
      expect(paginated.bookings[2].matchesTab(BookingListTab.cancelled, nowUtc),
          isTrue);
    });

    test('Cancellation models & BookingsLocalDataSource work as expected',
        () async {
      final est = RefundEstimateModel.fromJson({
        'pnr': 'PK8F3W9X',
        'policy_name': 'Advance Cancellation (>24h)',
        'refund_percentage': 90,
        'fare_refunded': '2250.00',
        'tax_refunded': '90.00',
        'cancellation_fee': '250.00',
        'non_refundable_service_fee': '50.00',
        'net_refund_amount': '1890.00',
      });
      expect(est.refundPercentage, 90);
      expect(est.netRefundAmount, 1890);
      expect(est.isNonRefundable, isFalse);

      final recs = RefundRecordModel.parseList({
        'refunds': [
          {
            'id': 'rf-1',
            'refund_number': 'RF-9901',
            'net_refund_amount': '1890.00',
            'status': 'PROCESSED',
            'seat_numbers': ['1A'],
          },
        ],
      }, fallbackPnr: 'PK8F3W9X');
      expect(recs.single.refundNumber, 'RF-9901');
      expect(recs.single.isProcessed, isTrue);

      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final local = BookingsLocalDataSourceImpl(PreferencesService(sp));
      final detail = BookingDetailModel.fromJson({
        'id': 'bk-1',
        'pnr': 'PK8F3W9X',
        'status': 'CONFIRMED',
        'total_gross_fare': '2500.00',
        'discount_amount': '0.00',
        'tax_amount': '100.00',
        'service_fee': '50.00',
        'net_amount': '2650.00',
        'seats': [
          {
            'seat_id': 's1',
            'seat_number': '1A',
            'passenger_name': 'Ali',
            'status': 'ACTIVE',
          },
        ],
      });
      await local.cacheBookingDetail(detail);
      final cachedDetail = await local.getCachedBookingDetail('PK8F3W9X');
      expect(cachedDetail?.pnr, 'PK8F3W9X');
      expect(cachedDetail?.activeSeats.single.seatNumber, '1A');
    });
  });

  group('Module 6 Screen Tests', () {
    Future<void> pumpRouter(
      WidgetTester tester, {
      required String initialLocation,
      Object? initialExtra,
      bool authenticated = true,
      required _FakeBookingsRepo bookingsRepo,
      _FakeTicketsRepo? ticketsRepo,
      _FakeCancellationsRepo? cancellationsRepo,
      _SpyBrightnessController? brightnessCtrl,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final authRepo = _FakeAuthRepo()
        ..storedUser = authenticated
            ? const AuthUser(
                id: 'u1',
                fullName: 'Ali Khan',
                phone: '+923001234567',
                email: 'ali@example.com',
                gender: 'MALE',
                role: 'PASSENGER',
                isVerified: true,
              )
            : null;

      final router = GoRouter(
        initialLocation: initialLocation,
        initialExtra: initialExtra,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Scaffold(body: Center(child: Text('HOME'))),
          ),
          GoRoute(
            path: AppRoutes.login,
            builder: (_, _) => const Scaffold(body: Center(child: Text('LOGIN'))),
          ),
          GoRoute(
            path: AppRoutes.register,
            builder: (_, _) =>
                const Scaffold(body: Center(child: Text('REGISTER'))),
          ),
          GoRoute(
            path: AppRoutes.myBookings,
            builder: (_, _) => const MyBookingsScreen(),
          ),
          GoRoute(
            path: AppRoutes.pnrLookup,
            builder: (_, _) => const PnrLookupScreen(),
          ),
          GoRoute(
            path: AppRoutes.bookingDetail,
            builder: (_, state) => BookingDetailScreen(
              pnr: state.pathParameters['pnr'] ?? '',
              initialDetail: state.extra is BookingDetail
                  ? state.extra as BookingDetail
                  : null,
            ),
          ),
          GoRoute(
            path: AppRoutes.tickets,
            builder: (_, state) => TicketsScreen(
              pnr: state.pathParameters['pnr'] ?? '',
            ),
          ),
          GoRoute(
            path: AppRoutes.cancelBooking,
            builder: (_, state) => CancelBookingScreen(
              pnr: state.pathParameters['pnr'] ?? '',
              initialDetail: state.extra is BookingDetail
                  ? state.extra as BookingDetail
                  : null,
            ),
          ),
          GoRoute(
            path: AppRoutes.cancelSeats,
            builder: (_, state) => CancelSeatsScreen(
              pnr: state.pathParameters['pnr'] ?? '',
              initialDetail: state.extra is BookingDetail
                  ? state.extra as BookingDetail
                  : null,
            ),
          ),
          GoRoute(
            path: AppRoutes.refundHistory,
            builder: (_, state) => RefundHistoryScreen(
              pnr: state.pathParameters['pnr'] ?? '',
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sp),
            hasInitialSessionProvider.overrideWith(
              () => _FixedSessionNotifier(authenticated),
            ),
            authRepositoryProvider.overrideWithValue(authRepo),
            isOnlineProvider.overrideWith((ref) => true),
            bookingsRepositoryProvider.overrideWithValue(bookingsRepo),
            ticketsRepositoryProvider
                .overrideWithValue(ticketsRepo ?? _FakeTicketsRepo()),
            cancellationsRepositoryProvider.overrideWithValue(
                cancellationsRepo ?? _FakeCancellationsRepo()),
            if (brightnessCtrl != null)
              qrScreenBrightnessProvider.overrideWithValue(brightnessCtrl),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('SCR-040 shows guest prompt when logged out without PNR search icon',
        (tester) async {
      await pumpRouter(
        tester,
        initialLocation: AppRoutes.myBookings,
        authenticated: false,
        bookingsRepo: _FakeBookingsRepo(),
      );

      expect(find.text('Log in to see your bookings'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      expect(find.byIcon(Icons.search_rounded), findsNothing);
    });

    testWidgets('SCR-040 filters tabs, falls back to cache offline, and opens SCR-046 PNR lookup',
        (tester) async {
      final futureDep = DateTime.now().toUtc().add(const Duration(days: 2));
      final repo = _FakeBookingsRepo()
        ..listResult = const Result.failure(NetworkFailure())
        ..cachedList = [
          BookingSummary(
            id: '1',
            pnr: 'PK8F3W9X',
            status: 'CONFIRMED',
            netAmount: 2650,
            originCity: 'Lahore',
            destinationCity: 'Islamabad',
            departureTimeUtc: futureDep,
            seatNumbers: const ['1A', '1B'],
          ),
          const BookingSummary(
            id: '2',
            pnr: 'PK9CANCEL',
            status: 'CANCELLED',
            netAmount: 1500,
            originCity: 'Multan',
            destinationCity: 'Karachi',
          ),
        ]
        ..detailResult = const Result.failure(
          PermissionFailure(message: 'Forbidden', statusCode: 403),
        );

      await pumpRouter(
        tester,
        initialLocation: AppRoutes.myBookings,
        bookingsRepo: repo,
      );

      expect(find.text('Showing saved offline copy.'), findsOneWidget);
      expect(find.text('PK8F3W9X'), findsOneWidget);
      expect(find.text('PK9CANCEL'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(TabBar),
          matching: find.text('Cancelled'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('PK8F3W9X'), findsNothing);
      expect(find.text('PK9CANCEL'), findsOneWidget);

      // Navigate to SCR-046 Lookup and test 403 non-leakage message
      await tester.tap(find.byIcon(Icons.search_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Find booking'), findsNWidgets(2));

      await tester.enterText(find.byType(TextField), 'PK999999');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Find booking'));
      await tester.pumpAndSettle();
      expect(
        find.text("We couldn't find a booking with that PNR."),
        findsOneWidget,
      );
    });

    testWidgets('SCR-041 Booking Detail shows CONFIRMED actions and SCR-042 QR pager maximizes brightness',
        (tester) async {
      final detail = _sampleDetail(status: 'CONFIRMED', seatCount: 2);
      final bookingsRepo = _FakeBookingsRepo()
        ..detailResult = Result.success(detail);
      final ticketsRepo = _FakeTicketsRepo()
        ..ticketsResult = const Result.success([
          Ticket(
            id: 't1',
            ticketNumber: 'TKT-01',
            pnr: 'PK8F3W9X',
            passengerName: 'Ali Khan',
            seatNumber: '1A',
            status: 'ISSUED',
            qrToken: 'TOKEN-1A',
          ),
          Ticket(
            id: 't2',
            ticketNumber: 'TKT-02',
            pnr: 'PK8F3W9X',
            passengerName: 'Sara Khan',
            seatNumber: '1B',
            status: 'CANCELLED',
            qrToken: 'TOKEN-1B',
          ),
        ]);
      final brightness = _SpyBrightnessController();

      await pumpRouter(
        tester,
        initialLocation: AppRoutes.bookingDetailPath('PK8F3W9X'),
        bookingsRepo: bookingsRepo,
        ticketsRepo: ticketsRepo,
        brightnessCtrl: brightness,
      );

      expect(find.text('View tickets'), findsOneWidget);
      expect(find.text('Cancel seats'), findsOneWidget);
      expect(find.text('Cancel booking'), findsOneWidget);

      await tester.tap(find.text('View tickets'));
      await tester.pumpAndSettle();

      expect(brightness.setMaxCalled, isTrue);
      expect(find.text('Ticket 1 of 2'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);

      // Swipe to page 2 (CANCELLED ticket -> no QR on TKT-02 card!)
      await tester.drag(find.byType(PageView), const Offset(-450, 0));
      await tester.pumpAndSettle();
      expect(find.text('Ticket 2 of 2'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(Card, 'TKT-02'),
          matching: find.byType(QrImageView),
        ),
        findsNothing,
      );
      expect(find.text('Cancelled'), findsNWidgets(2));
    });

    testWidgets('SCR-043 Cancel Booking opens refund policy & executes D-07 cancel',
        (tester) async {
      final cancelRepo = _FakeCancellationsRepo()
        ..estimateResult = const Result.success(
          RefundEstimate(
            pnr: 'PK8F3W9X',
            policyName: 'Advance Cancellation (>24h)',
            refundPercentage: 90,
            fareRefunded: 2250,
            taxRefunded: 90,
            cancellationFee: 400,
            nonRefundableServiceFee: 50,
            netRefundAmount: 1890,
          ),
        )
        ..cancelBookingResult = const Result.success(
          CancellationResult(
            pnr: 'PK8F3W9X',
            status: 'CANCELLED',
            refundNumber: 'RF-2026-11',
            netRefundAmount: 1890,
          ),
        );

      final bookingsRepo = _FakeBookingsRepo()
        ..detailResult = Result.success(_sampleDetail(status: 'CANCELLED', seatCount: 2));

      await pumpRouter(
        tester,
        initialLocation: AppRoutes.cancelBookingPath('PK8F3W9X'),
        initialExtra: _sampleDetail(status: 'CONFIRMED', seatCount: 2),
        bookingsRepo: bookingsRepo,
        cancellationsRepo: cancelRepo,
      );

      expect(find.text('PKR 1,890'), findsOneWidget);
      await tester.tap(find.text('View refund policy'));
      await tester.pumpAndSettle();
      expect(find.text('Refund policy tiers'), findsOneWidget);
      expect(find.text('Late Cancellation (<6h)'), findsOneWidget);

      // Dismiss bottom sheet
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      // Open D-07 confirmation & execute cancel
      await tester.tap(find.widgetWithText(ElevatedButton, 'Cancel booking'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel booking?'), findsOneWidget);
      expect(
        find.textContaining("You'll receive PKR 1,890 as a refund."),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, 'Cancel booking'),
        ),
      );
      await tester.pumpAndSettle();
      expect(cancelRepo.lastWholeCancelPnr, 'PK8F3W9X');
    });

    testWidgets('SCR-044 Cancel Seats uses full cancel endpoint when all active seats selected',
        (tester) async {
      final cancelRepo = _FakeCancellationsRepo()
        ..estimateResult = const Result.success(
          RefundEstimate(
            pnr: 'PK8F3W9X',
            policyName: 'Advance Cancellation (>24h)',
            refundPercentage: 90,
            fareRefunded: 2250,
            taxRefunded: 90,
            cancellationFee: 400,
            nonRefundableServiceFee: 50,
            netRefundAmount: 1890,
          ),
        )
        ..cancelBookingResult = const Result.success(
          CancellationResult(
            pnr: 'PK8F3W9X',
            status: 'CANCELLED',
            refundNumber: 'RF-ALL-1',
            netRefundAmount: 1890,
          ),
        );

      final bookingsRepo = _FakeBookingsRepo()
        ..detailResult = Result.success(_sampleDetail(status: 'CANCELLED', seatCount: 2));

      await pumpRouter(
        tester,
        initialLocation: AppRoutes.cancelSeatsPath('PK8F3W9X'),
        initialExtra: _sampleDetail(status: 'CONFIRMED', seatCount: 2),
        bookingsRepo: bookingsRepo,
        cancellationsRepo: cancelRepo,
      );

      await tester.tap(find.text('Seat 1A · Ali Khan'));
      await tester.pumpAndSettle();
      expect(cancelRepo.lastEstimateSeatIds, ['seat-1']);

      await tester.tap(find.text('Seat 1B · Sara Khan'));
      await tester.pumpAndSettle();
      expect(
        find.text('All active seats selected — this will cancel the entire booking.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel selected seats'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel booking?'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, 'Cancel booking'),
        ),
      );
      await tester.pumpAndSettle();
      expect(cancelRepo.lastWholeCancelPnr, 'PK8F3W9X');
    });

    testWidgets('SCR-045 Refund History renders processed refund notice & badge',
        (tester) async {
      final cancelRepo = _FakeCancellationsRepo()
        ..refundHistoryResult = const Result.success([
          RefundRecord(
            id: 'r1',
            refundNumber: 'RF-2026-88',
            pnr: 'PK8F3W9X',
            netRefundAmount: 1890,
            status: 'PROCESSED',
            seatNumbers: ['1A'],
          ),
        ]);

      await pumpRouter(
        tester,
        initialLocation: AppRoutes.refundHistoryPath('PK8F3W9X'),
        bookingsRepo: _FakeBookingsRepo(),
        cancellationsRepo: cancelRepo,
      );

      expect(find.text('RF-2026-88'), findsOneWidget);
      expect(find.text('Processed'), findsOneWidget);
      expect(
        find.text('Refunds may take a few days to reach your account.'),
        findsOneWidget,
      );
    });
  });
}
