import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/domain/repositories/booking_wizard_repository.dart';
import 'package:bus_app/features/booking_wizard/presentation/providers/booking_wizard_provider.dart';
import 'package:bus_app/features/payment/data/datasources/payment_local_datasource.dart';
import 'package:bus_app/features/payment/data/models/payment_models.dart';
import 'package:bus_app/features/payment/domain/entities/payment_entities.dart';
import 'package:bus_app/features/payment/domain/repositories/payment_repository.dart';
import 'package:bus_app/features/payment/presentation/providers/payment_provider.dart';
import 'package:bus_app/features/payment/presentation/screens/checkout_return_screen.dart';
import 'package:bus_app/features/payment/presentation/screens/payment_screen.dart';
import 'package:bus_app/features/payment/presentation/screens/stripe_checkout_webview_screen.dart';
import 'package:bus_app/features/tickets/data/datasources/tickets_local_datasource.dart';
import 'package:bus_app/features/tickets/data/models/ticket_model.dart';
import 'package:bus_app/features/tickets/domain/entities/ticket.dart';
import 'package:bus_app/features/tickets/domain/repositories/tickets_repository.dart';
import 'package:bus_app/features/tickets/presentation/providers/tickets_provider.dart';
import 'package:bus_app/features/tickets/presentation/widgets/ticket_qr_card.dart';

class _FakePaymentRepo implements PaymentRepository {
  Result<PaymentInitiation>? initiateResult;
  Result<PaymentVerification>? verifyResult;
  Result<PaymentVerification>? mockConfirmResult;
  final List<Result<BookingPaymentSnapshot>> bookingPollQueue = [];
  Result<BookingPaymentSnapshot>? fallbackBookingResult;
  Result<List<PaymentRecord>> paymentsResult = const Result.success([]);
  Result<PaymentReceipt>? receiptResult;
  Result<void> cancelResult = const Result.success(null);

  String? lastInitiatedPnr;
  String? lastVerifiedSessionId;
  String? lastMockConfirmedPnr;
  String? lastCancelledPnr;
  PendingCheckoutContext? _pendingCheckout;

  @override
  Future<Result<PaymentInitiation>> initiatePayment({
    required String pnr,
  }) async {
    lastInitiatedPnr = pnr;
    final res = initiateResult!;
    if (res is Success<PaymentInitiation>) {
      _pendingCheckout = PendingCheckoutContext(
        pnr: pnr,
        sessionId: res.data.sessionId,
      );
    }
    return res;
  }

  @override
  Future<Result<PaymentVerification>> verifyStripeSession({
    required String sessionId,
    String? pnr,
  }) async {
    lastVerifiedSessionId = sessionId;
    return verifyResult ??
        Result.success(
          PaymentVerification(
            pnr: pnr ?? 'PK8F3W9X',
            sessionId: sessionId,
            status: 'CONFIRMED',
            paymentStatus: 'PAID',
            receiptNumber: 'RCPT-001',
          ),
        );
  }

  @override
  Future<Result<PaymentVerification>> confirmMockPayment({
    required String pnr,
    String status = 'SUCCESS',
  }) async {
    lastMockConfirmedPnr = pnr;
    return mockConfirmResult ??
        Result.success(
          PaymentVerification(
            pnr: pnr,
            sessionId: '',
            status: 'CONFIRMED',
            paymentStatus: 'PAID',
            receiptNumber: 'RCPT-MOCK-1',
          ),
        );
  }

  @override
  Future<Result<BookingPaymentSnapshot>> getBookingStatus(String pnr) async {
    if (bookingPollQueue.isNotEmpty) {
      return bookingPollQueue.removeAt(0);
    }
    return fallbackBookingResult!;
  }

  @override
  Future<Result<List<PaymentRecord>>> getPaymentsByBooking(String pnr) async =>
      paymentsResult;

  @override
  Future<Result<PaymentReceipt>> getPaymentReceipt(String receiptNumber) async =>
      receiptResult ??
      const Result.failure(ServerFailure(message: 'No receipt'));

  @override
  Future<Result<void>> cancelPendingBooking({
    required String pnr,
    String reason = 'Cancelled by passenger before payment',
  }) async {
    lastCancelledPnr = pnr;
    if (cancelResult.isSuccess) {
      _pendingCheckout = null;
    }
    return cancelResult;
  }

  @override
  Future<void> savePendingCheckout({
    required String pnr,
    required String sessionId,
  }) async {
    _pendingCheckout = PendingCheckoutContext(pnr: pnr, sessionId: sessionId);
  }

  @override
  PendingCheckoutContext? getPendingCheckout() => _pendingCheckout;

  @override
  Future<void> clearPendingCheckout() async {
    _pendingCheckout = null;
  }
}

class _FakeTicketsRepo implements TicketsRepository {
  Result<List<Ticket>> ticketsResult = const Result.success([]);
  Result<Uint8List> pdfResult = Result.success(Uint8List.fromList([1, 2, 3]));
  List<Ticket> cached = const [];

  @override
  Future<Result<List<Ticket>>> getTicketsByBooking(String pnr) async =>
      ticketsResult;

  @override
  Future<Result<Uint8List>> downloadTicketPdf(String ticketNumber) async =>
      pdfResult;

  @override
  Future<List<Ticket>> getCachedTickets(String pnr) async => cached;
}

class _FakePdfExporter implements PdfPassExporter {
  String? exportedTicketNumber;
  Result<String> result = const Result.success('/tmp/SafarLine_TKT.pdf');

  @override
  Future<Result<String>> exportAndShare(String ticketNumber) async {
    exportedTicketNumber = ticketNumber;
    return result;
  }
}

class _FakeCheckoutLauncher implements CheckoutUrlLauncher {
  String? launchedUrl;
  bool shouldSucceed = true;

  @override
  Future<bool> launchCheckoutUrl(String url) async {
    launchedUrl = url;
    return shouldSucceed;
  }
}

class _DummyWizardRepo implements BookingWizardRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

BookingCreated _sampleBooking({int expiresOffsetMinutes = 9}) {
  return BookingCreated(
    id: 'bk-1',
    pnr: 'PK8F3W9X',
    status: 'PENDING',
    totalGrossFare: 2500,
    discountAmount: 0,
    taxAmount: 100,
    serviceFee: 50,
    netAmount: 2650,
    expiresAtUtc:
        DateTime.now().toUtc().add(Duration(minutes: expiresOffsetMinutes)),
    routeLabel: 'Lahore → Islamabad',
    seatNumbers: const ['A1'],
  );
}

BookingPaymentSnapshot _confirmedSnapshot({String pnr = 'PK8F3W9X'}) {
  return BookingPaymentSnapshot(
    id: 'bk-1',
    pnr: pnr,
    status: 'CONFIRMED',
    totalGrossFare: 2500,
    discountAmount: 0,
    taxAmount: 100,
    serviceFee: 50,
    netAmount: 2650,
    expiresAtUtc: DateTime.now().toUtc().add(const Duration(minutes: 9)),
    routeLabel: 'Lahore → Islamabad',
    originTerminal: 'Bus Stand Lahore',
    destinationTerminal: 'Faizabad',
    seatNumbers: const ['A1'],
    receiptNumber: 'RCPT-2026-01',
  );
}

Ticket _sampleTicket({
  String status = 'ISSUED',
  String qrToken = 'QR-TOKEN-PK8F3W9X-A1',
  String qrDataUri = '',
}) {
  return Ticket(
    id: 'tkt-1',
    ticketNumber: 'TKT-PK8F3W9X-01',
    pnr: 'PK8F3W9X',
    passengerName: 'Ali Khan',
    seatNumber: 'A1',
    status: status,
    qrToken: qrToken,
    qrDataUri: qrDataUri,
    routeName: 'Lahore → Islamabad',
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Module 5 DTO & Local Datasource Tests', () {
    test('PaymentInitiationModel parses hosted & Variant B payloads', () {
      final variantA = PaymentInitiationModel.fromJson({
        'pnr': 'PK8F3W9X',
        'checkout_url': 'https://checkout.stripe.com/pay/cs_test_1',
        'session_id': 'cs_test_1',
        'status': 'INITIATED',
      });
      expect(variantA.hasCheckoutUrl, isTrue);
      expect(variantA.sessionId, 'cs_test_1');

      final variantB = PaymentInitiationModel.fromJson({
        'payment': {
          'id': 'pay-2',
          'client_secret': 'pi_secret_2',
          'publishable_key': 'pk_test_2',
        },
      }, fallbackPnr: 'PK8F3W9X');
      expect(variantB.hasCheckoutUrl, isFalse);
      expect(variantB.clientSecret, 'pi_secret_2');
      expect(variantB.publishableKey, 'pk_test_2');
      expect(variantB.pnr, 'PK8F3W9X');

      final nestedGateway = PaymentInitiationModel.fromJson({
        'payment': {
          'id': '14bf6f0d-57c5-40eb-9e4a-04bbbb770d1a',
          'booking_pnr': 'PK2QNN6G',
          'status': 'INITIATED',
          'gateway_reference': 'cs_test_a0xKqDC23bTFA3S6',
        },
        'gateway': {
          'success': true,
          'gateway_reference': 'cs_test_a0xKqDC23bTFA3S6',
          'checkout_url': 'https://checkout.stripe.com/g/pay/cs_test_a0xKqDC23bTFA3S6',
          'client_secret': null,
          'raw_data': {
            'id': 'cs_test_a0xKqDC23bTFA3S6',
            'url': 'https://checkout.stripe.com/g/pay/cs_test_a0xKqDC23bTFA3S6',
          },
        },
      });
      expect(nestedGateway.pnr, 'PK2QNN6G');
      expect(nestedGateway.hasCheckoutUrl, isTrue);
      expect(
        nestedGateway.checkoutUrl,
        'https://checkout.stripe.com/g/pay/cs_test_a0xKqDC23bTFA3S6',
      );
      expect(nestedGateway.sessionId, 'cs_test_a0xKqDC23bTFA3S6');
      expect(nestedGateway.clientSecret, isEmpty);
    });

    test('TicketModel parses O-14 formats & decodes valid base64 data URI', () {
      // 1x1 transparent PNG
      const tinyPngBase64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';
      final list = TicketModel.parseList({
        'pnr': 'PK8F3W9X',
        'route_name': 'Lahore → Islamabad',
        'tickets': [
          {
            'id': 't1',
            'ticket_number': 'TKT-001',
            'seat_number': 'A1',
            'passenger_name': 'Sara Khan',
            'status': 'ISSUED',
            'qr_data_uri': 'data:image/png;base64,$tinyPngBase64',
            'qr_token': 'TOKEN-1',
          },
          {
            'id': 't2',
            'ticket_number': 'TKT-002',
            'seat': {'seat_number': 'A2'},
            'passenger': {'full_name': 'Zain Ali'},
            'status': 'CANCELLED',
            'qr_code_base64': 'not-valid-base64!!!',
            'qr_token': 'TOKEN-2',
          },
        ],
      });

      expect(list.length, 2);
      expect(list.first.routeName, 'Lahore → Islamabad');
      expect(list.first.tryDecodeQrBytes(), isNotNull);
      expect(list.last.passengerName, 'Zain Ali');
      expect(list.last.seatNumber, 'A2');
      expect(list.last.isCancelled, isTrue);
      expect(list.last.tryDecodeQrBytes(), isNull);
    });

    test('BookingPaymentSnapshotModel and PaymentReceiptModel parse nested JSON',
        () {
      final booking = BookingPaymentSnapshotModel.fromJson({
        'id': 'b1',
        'pnr': 'PK123456',
        'status': 'CONFIRMED',
        'total_gross_fare': '3000.00',
        'discount_amount': '300.00',
        'tax_amount': '150.00',
        'service_fee': '50.00',
        'net_amount': '2900.00',
        'origin': {'terminal_name': 'Thokar Niaz Baig'},
        'destination': {'terminal_name': 'Faizabad'},
        'seats': [
          {'seat_number': '1B'},
          {'seat_number': '1C'},
        ],
      });
      expect(booking.isConfirmed, isTrue);
      expect(booking.routeLabel, 'Thokar Niaz Baig → Faizabad');
      expect(booking.seatNumbers, ['1B', '1C']);
      expect(booking.netAmount, 2900);

      final receipt = PaymentReceiptModel.fromJson({
        'receipt': {
          'receipt_number': 'RCPT-99',
          'pnr': 'PK123456',
          'breakdown': {
            'gross_fare': '3000.00',
            'discount_amount': '300.00',
            'tax_amount': '150.00',
            'service_fee': '50.00',
            'total_paid': '2900.00',
          },
        },
      });
      expect(receipt.receiptNumber, 'RCPT-99');
      expect(receipt.totalPaid, 2900);
    });

    test('Local datasources persist and clear cached tickets & pending checkout',
        () async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final prefs = PreferencesService(sp);

      final tktLocal = TicketsLocalDataSourceImpl(prefs);
      final encodedTicket = TicketModel.fromJson(const {
        'id': '1',
        'ticket_number': 'TKT-1',
        'pnr': 'PK8F3W9X',
        'passenger_name': 'Ali',
        'seat_number': 'A1',
        'status': 'ISSUED',
        'qr_token': 'TK-1',
      });
      await tktLocal.cacheTickets('PK8F3W9X', [encodedTicket]);
      final cached = await tktLocal.getCachedTickets('PK8F3W9X');
      expect(cached.length, 1);
      expect(cached.first.ticketNumber, 'TKT-1');

      final payLocal = PaymentLocalDataSourceImpl(prefs);
      await payLocal.savePendingCheckout(pnr: 'PK8F3W9X', sessionId: 'cs_1');
      expect(payLocal.getPendingCheckout()?.sessionId, 'cs_1');
      await payLocal.clearPendingCheckout();
      expect(payLocal.getPendingCheckout(), isNull);
    });
  });

  group('Module 5 Screen & Widget Tests', () {
    Future<GoRouter> pumpModule5Router(
      WidgetTester tester, {
      required String initialLocation,
      Object? initialExtra,
      required _FakePaymentRepo paymentRepo,
      required _FakeTicketsRepo ticketsRepo,
      required _FakeCheckoutLauncher launcher,
      required _FakePdfExporter pdfExporter,
      Duration pollTimeout = const Duration(seconds: 1),
    }) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final router = GoRouter(
        initialLocation: initialLocation,
        initialExtra: initialExtra,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('HOME_SCREEN')),
            ),
          ),
          GoRoute(
            path: AppRoutes.payment,
            builder: (context, state) => PaymentScreen(
              args: state.extra is PaymentScreenArgs
                  ? state.extra as PaymentScreenArgs
                  : (state.extra is BookingCreated
                      ? PaymentScreenArgs(booking: state.extra as BookingCreated)
                      : null),
            ),
          ),
          GoRoute(
            path: AppRoutes.stripeCheckout,
            builder: (context, state) {
              final args = state.extra as StripeCheckoutWebViewArgs;
              return Scaffold(
                body: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('WEBVIEW_${args.checkoutUrl}'),
                    ElevatedButton(
                      onPressed: () => context.pop(
                        StripeCheckoutResult(status: 'success', pnr: args.pnr),
                      ),
                      child: const Text('Complete WebView'),
                    ),
                  ],
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.checkoutReturn,
            builder: (context, state) => CheckoutReturnScreen(
              args: state.extra is CheckoutReturnArgs
                  ? state.extra as CheckoutReturnArgs
                  : CheckoutReturnArgs(
                      pnr: state.uri.queryParameters['pnr'],
                      sessionId: state.uri.queryParameters['session_id'],
                      returnStatus: state.uri.queryParameters['status'],
                    ),
            ),
          ),
          GoRoute(
            path: AppRoutes.bookingDetail,
            builder: (context, state) => Scaffold(
              body: Center(
                child: Text('BOOKING_DETAIL_${state.pathParameters['pnr']}'),
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sp),
            isOnlineProvider.overrideWith((ref) => true),
            bookingWizardRepositoryProvider
                .overrideWithValue(_DummyWizardRepo()),
            paymentRepositoryProvider.overrideWithValue(paymentRepo),
            ticketsRepositoryProvider.overrideWithValue(ticketsRepo),
            checkoutUrlLauncherProvider.overrideWithValue(launcher),
            pdfPassExporterProvider.overrideWithValue(pdfExporter),
            paymentPollIntervalProvider
                .overrideWithValue(const Duration(milliseconds: 5)),
            paymentPollTimeoutProvider.overrideWithValue(pollTimeout),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [AppLocalizations.delegate],
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      return router;
    }

    testWidgets(
      'SCR-032 shows Stripe-only checkout, sandbox confirm leads to QR tickets & receipt',
      (tester) async {
        final payRepo = _FakePaymentRepo()
          ..fallbackBookingResult = Result.success(_confirmedSnapshot())
          ..paymentsResult = const Result.success([
            PaymentRecord(
              id: 'p1',
              pnr: 'PK8F3W9X',
              method: 'STRIPE',
              status: 'SUCCESS',
              amount: 2650,
              receiptNumber: 'RCPT-2026-01',
            ),
          ])
          ..receiptResult = const Result.success(
            PaymentReceipt(
              receiptNumber: 'RCPT-2026-01',
              pnr: 'PK8F3W9X',
              grossFare: 2500,
              discountAmount: 0,
              taxAmount: 100,
              serviceFee: 50,
              totalPaid: 2650,
            ),
          );
        final ticketsRepo = _FakeTicketsRepo()
          ..ticketsResult = Result.success([_sampleTicket()]);
        final launcher = _FakeCheckoutLauncher();
        final exporter = _FakePdfExporter();

        await pumpModule5Router(
          tester,
          initialLocation: AppRoutes.payment,
          initialExtra: _sampleBooking(),
          paymentRepo: payRepo,
          ticketsRepo: ticketsRepo,
          launcher: launcher,
          pdfExporter: exporter,
        );

        expect(find.text('PK8F3W9X'), findsOneWidget);
        expect(find.text('Stripe'), findsOneWidget);
        expect(find.text('PKR 2,650'), findsOneWidget);
        expect(find.text('Pay (sandbox)'), findsOneWidget);

        // Tap sandbox confirm -> navigates to SCR-034 -> Confirmed with QR & receipt
        await tester.tap(find.text('Pay (sandbox)'));
        await tester.pumpAndSettle();

        expect(payRepo.lastMockConfirmedPnr, 'PK8F3W9X');
        expect(find.text('Booking confirmed'), findsOneWidget);
        expect(find.text('TKT-PK8F3W9X-01'), findsOneWidget);
        expect(find.byType(QrImageView), findsOneWidget);
        expect(find.text('Done'), findsOneWidget);

        // Tap View receipt -> smoothly reveals receipt section
        await tester.tap(find.text('View receipt'));
        await tester.pumpAndSettle();
        expect(find.text('Receipt No.: RCPT-2026-01'), findsOneWidget);

        // Trigger PDF Download
        await tester.scrollUntilVisible(
          find.text('Download PDF Pass'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Download PDF Pass'));
        await tester.pumpAndSettle();
        expect(exporter.exportedTicketNumber, 'TKT-PK8F3W9X-01');

        // Tap Done -> Home
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.text('HOME_SCREEN'), findsOneWidget);
      },
    );

    testWidgets(
      'SCR-032 Pay with Stripe opens in-app WebView checkout and return verifies into SCR-034',
      (tester) async {
        final payRepo = _FakePaymentRepo()
          ..initiateResult = const Result.success(
            PaymentInitiation(
              pnr: 'PK8F3W9X',
              checkoutUrl: 'https://checkout.stripe.com/pay/cs_live_1',
              sessionId: 'cs_live_1',
            ),
          )
          ..fallbackBookingResult = Result.success(_confirmedSnapshot());
        final ticketsRepo = _FakeTicketsRepo()
          ..ticketsResult = Result.success([_sampleTicket()]);
        final launcher = _FakeCheckoutLauncher();

        await pumpModule5Router(
          tester,
          initialLocation: AppRoutes.payment,
          initialExtra: _sampleBooking(),
          paymentRepo: payRepo,
          ticketsRepo: ticketsRepo,
          launcher: launcher,
          pdfExporter: _FakePdfExporter(),
        );

        await tester.tap(find.textContaining('Pay with Stripe'));
        await tester.pumpAndSettle();

        expect(
          find.text('WEBVIEW_https://checkout.stripe.com/pay/cs_live_1'),
          findsOneWidget,
        );

        // Simulate Stripe redirecting to safarline://checkout/return?status=success -> SCR-034 verifies session
        await tester.tap(find.text('Complete WebView'));
        await tester.pumpAndSettle();

        expect(payRepo.lastVerifiedSessionId, 'cs_live_1');
        expect(find.text('Booking confirmed'), findsOneWidget);
      },
    );

    testWidgets('SCR-032 D-06 back dialog cancels pending booking cleanly',
        (tester) async {
      final payRepo = _FakePaymentRepo();
      await pumpModule5Router(
        tester,
        initialLocation: AppRoutes.payment,
        initialExtra: _sampleBooking(),
        paymentRepo: payRepo,
        ticketsRepo: _FakeTicketsRepo(),
        launcher: _FakeCheckoutLauncher(),
        pdfExporter: _FakePdfExporter(),
      );

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Leave payment?'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, 'Cancel booking'),
        ),
      );
      await tester.pumpAndSettle();

      expect(payRepo.lastCancelledPnr, 'PK8F3W9X');
      expect(find.text('HOME_SCREEN'), findsOneWidget);
    });

    testWidgets(
      'SCR-034 failed/unpaid checkout shows not-charged copy & Try again -> SCR-032',
      (tester) async {
        final payRepo = _FakePaymentRepo()
          ..verifyResult = const Result.success(
            PaymentVerification(
              pnr: 'PK8F3W9X',
              sessionId: 'cs_cancel_1',
              status: 'FAILED',
              paymentStatus: 'UNPAID',
            ),
          )
          ..fallbackBookingResult = Result.success(
            BookingPaymentSnapshot.fromBookingCreated(_sampleBooking()),
          );

        await pumpModule5Router(
          tester,
          initialLocation:
              '${AppRoutes.checkoutReturn}?pnr=PK8F3W9X&session_id=cs_cancel_1&status=cancel',
          paymentRepo: payRepo,
          ticketsRepo: _FakeTicketsRepo(),
          launcher: _FakeCheckoutLauncher(),
          pdfExporter: _FakePdfExporter(),
        );
        await tester.pumpAndSettle();

        expect(find.text('Payment was not completed'), findsOneWidget);
        expect(find.text("You haven't been charged."), findsOneWidget);

        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(find.text('Step 3 of 3'), findsOneWidget);
      },
    );

    testWidgets(
      'SCR-034 poll timeout shows Still Confirming state with Check again & View my booking',
      (tester) async {
        final payRepo = _FakePaymentRepo()
          ..verifyResult = const Result.success(
            PaymentVerification(
              pnr: 'PK8F3W9X',
              sessionId: 'cs_slow_1',
              status: 'PENDING',
              paymentStatus: 'OPEN',
            ),
          )
          ..fallbackBookingResult = Result.success(
            BookingPaymentSnapshot.fromBookingCreated(_sampleBooking()),
          );

        await pumpModule5Router(
          tester,
          initialLocation:
              '${AppRoutes.checkoutReturn}?pnr=PK8F3W9X&session_id=cs_slow_1',
          paymentRepo: payRepo,
          ticketsRepo: _FakeTicketsRepo(),
          launcher: _FakeCheckoutLauncher(),
          pdfExporter: _FakePdfExporter(),
          pollTimeout: const Duration(milliseconds: 25),
        );
        await tester.pumpAndSettle();

        expect(
          find.text("We're still confirming your payment"),
          findsOneWidget,
        );
        expect(find.text("You haven't been charged."), findsNothing);
        expect(find.text('Check again'), findsOneWidget);

        await tester.tap(find.text('View my booking'));
        await tester.pumpAndSettle();
        expect(find.text('BOOKING_DETAIL_PK8F3W9X'), findsOneWidget);
      },
    );

    testWidgets('TicketQrCard masks cancelled ticket QR and hides PDF button',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [AppLocalizations.delegate],
          home: Scaffold(
            body: SingleChildScrollView(
              child: TicketQrCard(
                ticket: _sampleTicket(
                  status: 'CANCELLED',
                  qrToken: base64Encode(utf8.encode('TICKET')),
                ),
                onDownloadPdf: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cancelled'), findsNWidgets(2));
      expect(find.text('Download PDF Pass'), findsNothing);
    });
  });
}
