import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/widgets/safar_bottom_nav_shell.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';
import 'package:bus_app/features/booking_wizard/presentation/widgets/coach_seat_map.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';
import 'package:bus_app/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:bus_app/features/bookings/presentation/providers/bookings_provider.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';
import 'package:bus_app/features/cancellations/domain/repositories/cancellations_repository.dart';
import 'package:bus_app/features/cancellations/presentation/providers/cancellations_provider.dart';
import 'package:bus_app/features/cancellations/presentation/screens/cancel_booking_screen.dart';
import 'package:bus_app/features/search/domain/entities/popular_route.dart';
import 'package:bus_app/features/search/domain/repositories/search_repository.dart';
import 'package:bus_app/features/search/presentation/providers/search_provider.dart';

class _FakeSearchRepo implements SearchRepository {
  int popularCalls = 0;

  @override
  Future<Result<List<PopularRoute>>> getPopularRoutes() async {
    popularCalls++;
    return const Result.success([
      PopularRoute(
        routeId: 'r1',
        code: 'LHR-ISB',
        name: 'Lahore to Islamabad',
        origin: 'Lahore',
        destination: 'Islamabad',
      ),
    ]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ZeroRefundCancellationsRepo implements CancellationsRepository {
  @override
  Future<Result<RefundEstimate>> estimateRefund({
    required String pnr,
    List<String> seatIds = const [],
  }) async {
    return const Result.success(
      RefundEstimate(
        pnr: 'PK8F3W9X',
        policyName: 'Late Cancellation (<6h)',
        refundPercentage: 0,
        fareRefunded: 0,
        taxRefunded: 0,
        cancellationFee: 2500,
        nonRefundableServiceFee: 50,
        netRefundAmount: 0,
      ),
    );
  }

  @override
  Future<Result<List<CancellationPolicyTier>>> getPolicies() async =>
      const Result.success([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubBookingsRepo implements BookingsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Module 8 Cross-Cutting QA Regression Suite', () {
    testWidgets(
      'TC-28 CoachSeatMap preserves left-to-right seat geometry & driver layout under Urdu RTL',
      (tester) async {
        const seats = [
          SeatItem(
            id: 's1',
            seatNumber: '1A',
            deck: 1,
            row: 1,
            column: 1,
            seatType: 'STANDARD',
            isLadiesOnly: false,
            status: 'AVAILABLE',
            fare: 2500,
            isAvailable: true,
          ),
          SeatItem(
            id: 's2',
            seatNumber: '1B',
            deck: 1,
            row: 1,
            column: 2,
            seatType: 'STANDARD',
            isLadiesOnly: false,
            status: 'AVAILABLE',
            fare: 2500,
            isAvailable: true,
          ),
          SeatItem(
            id: 's3',
            seatNumber: '1C',
            deck: 1,
            row: 1,
            column: 3,
            seatType: 'STANDARD',
            isLadiesOnly: false,
            status: 'AVAILABLE',
            fare: 2500,
            isAvailable: true,
          ),
          SeatItem(
            id: 's4',
            seatNumber: '1D',
            deck: 1,
            row: 1,
            column: 4,
            seatType: 'STANDARD',
            isLadiesOnly: false,
            status: 'AVAILABLE',
            fare: 2500,
            isAvailable: true,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            locale: const Locale('ur'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(
              body: Directionality(
                textDirection: TextDirection.rtl,
                child: CoachSeatMap(
                  seats: seats,
                  activeDeck: 1,
                  activeGender: 'MALE',
                  selectedSeatIds: const {'s1'},
                  onSeatTap: (_) {},
                  onFemaleRestrictedTap: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final pos1A = tester.getTopLeft(find.text('1A')).dx;
        final pos1B = tester.getTopLeft(find.text('1B')).dx;
        final pos1D = tester.getTopLeft(find.text('1D')).dx;
        expect(pos1A < pos1B, isTrue);
        expect(pos1B < pos1D, isTrue);

        // Front entrance remains physically left of Driver even in Urdu RTL.
        final entranceX = tester.getTopLeft(find.text('سامنے کا دروازہ')).dx;
        final driverX = tester.getTopLeft(find.text('ڈرائیور')).dx;
        expect(entranceX < driverX, isTrue);
      },
    );

    testWidgets(
      'Section 4 Root bottom-nav requires second back press within 2s to exit',
      (tester) async {
        var systemPopCalled = false;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemNavigator.pop') {
            systemPopCalled = true;
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        SharedPreferences.setMockInitialValues({});
        final sp = await SharedPreferences.getInstance();

        final router = GoRouter(
          initialLocation: AppRoutes.home,
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (_, _, shell) => SafarBottomNavShell(
                navigationShell: shell,
              ),
              branches: [
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: AppRoutes.home,
                      builder: (_, _) => const Center(child: Text('TAB_HOME')),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: AppRoutes.routes,
                      builder: (_, _) => const Center(child: Text('TAB_ROUTES')),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: AppRoutes.myBookings,
                      builder: (_, _) =>
                          const Center(child: Text('TAB_BOOKINGS')),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: AppRoutes.more,
                      builder: (_, _) => const Center(child: Text('TAB_MORE')),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sp),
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

        // 1st back press -> shows snackbar, does not exit
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(find.text('Press back again to exit'), findsOneWidget);
        expect(systemPopCalled, isFalse);

        // 2nd back press within 2s -> exits via SystemNavigator.pop
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(systemPopCalled, isTrue);
      },
    );

    test(
      'TC-27 Reconnecting from offline -> online auto-refreshes popular routes',
      () async {
        final searchRepo = _FakeSearchRepo();
        final controller = StreamController<bool>.broadcast();
        addTearDown(controller.close);

        final container = ProviderContainer(
          overrides: [
            searchRepositoryProvider.overrideWithValue(searchRepo),
            connectivityStreamProvider.overrideWith((ref) => controller.stream),
          ],
        );
        addTearDown(container.dispose);

        // Keep popularRoutesProvider observed like a mounted ConsumerWidget in Riverpod 3.
        final sub = container.listen(popularRoutesProvider, (_, _) {});
        addTearDown(sub.close);

        await container.read(popularRoutesProvider.future);
        final initialCalls = searchRepo.popularCalls;
        expect(initialCalls, 1);

        controller.add(false);
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(container.read(isOnlineProvider), isFalse);

        controller.add(true);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(searchRepo.popularCalls, greaterThan(initialCalls));
      },
    );

    testWidgets(
      'TC-23 Late cancellation (<6h, 0% refund) warns passenger in SCR-043 & D-07',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final sp = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sp),
              bookingsRepositoryProvider.overrideWithValue(_StubBookingsRepo()),
              cancellationsRepositoryProvider
                  .overrideWithValue(_ZeroRefundCancellationsRepo()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              locale: const Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: CancelBookingScreen(
                pnr: 'PK8F3W9X',
                initialDetail: BookingDetail(
                  id: 'b1',
                  pnr: 'PK8F3W9X',
                  status: 'CONFIRMED',
                  totalGrossFare: 2500,
                  discountAmount: 0,
                  taxAmount: 100,
                  serviceFee: 50,
                  netAmount: 2650,
                  originCity: 'Lahore',
                  destinationCity: 'Islamabad',
                  departureTimeUtc:
                      DateTime.now().toUtc().add(const Duration(hours: 2)),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('0%'), findsOneWidget);
        expect(
          find.text(
            "This booking is non-refundable. You won't receive any refund.",
          ),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(ElevatedButton, 'Cancel booking'));
        await tester.pumpAndSettle();
        expect(find.text('Cancel booking?'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(
              "This booking is non-refundable. You won't receive any refund.",
            ),
          ),
          findsOneWidget,
        );
      },
    );
  });
}
