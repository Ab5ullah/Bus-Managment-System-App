import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
import 'package:bus_app/features/auth/domain/entities/auth_user.dart';
import 'package:bus_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/bootstrap/presentation/providers/bootstrap_provider.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';
import 'package:bus_app/features/cancellations/domain/repositories/cancellations_repository.dart';
import 'package:bus_app/features/cancellations/presentation/providers/cancellations_provider.dart';
import 'package:bus_app/features/more/presentation/screens/contact_support_screen.dart';
import 'package:bus_app/features/more/presentation/screens/faq_screen.dart';
import 'package:bus_app/features/more/presentation/screens/more_screen.dart';
import 'package:bus_app/features/more/presentation/screens/settings_screen.dart';
import 'package:bus_app/features/more/presentation/screens/terms_policy_screen.dart';
import 'package:bus_app/features/profile/data/datasources/profile_local_datasource.dart';
import 'package:bus_app/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:bus_app/features/profile/data/models/profile_models.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';
import 'package:bus_app/features/profile/domain/repositories/profile_repository.dart';
import 'package:bus_app/features/profile/presentation/providers/profile_provider.dart';
import 'package:bus_app/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:bus_app/features/profile/presentation/screens/edit_saved_passenger_screen.dart';
import 'package:bus_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:bus_app/features/profile/presentation/screens/saved_passengers_screen.dart';

class _FixedSessionNotifier extends HasInitialSessionNotifier {
  _FixedSessionNotifier(this._value);
  final bool _value;

  @override
  bool build() => _value;
}

class _FakeAuthRepo implements AuthRepository {
  AuthUser? storedUser;
  bool logoutCalled = false;

  @override
  Future<AuthUser?> getStoredUser() async => storedUser;

  @override
  Future<void> logout() async {
    logoutCalled = true;
    storedUser = null;
  }

  @override
  Future<void> clearLocalSession() async {
    storedUser = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfileRepo implements ProfileRepository {
  UserProfile profile = const UserProfile(
    id: 'u1',
    fullName: 'Sara Khan',
    gender: 'FEMALE',
    cnicOrId: '35202-1234567-1',
    emergencyContact: '+923001112233',
  );
  List<SavedPassenger> saved = [
    const SavedPassenger(
      id: 'sp-1',
      fullName: 'Sara Khan',
      gender: 'FEMALE',
      age: 26,
      cnicOrId: '35202-1234567-1',
    ),
  ];

  bool updateCalled = false;
  String? deletedId;
  String? createdName;

  @override
  Future<Result<UserProfile>> getProfile() async => Result.success(profile);

  @override
  Future<Result<UserProfile>> updateProfile({
    required String fullName,
    required String gender,
    DateTime? dateOfBirth,
    String? cnicOrId,
    String? emergencyContact,
  }) async {
    updateCalled = true;
    profile = UserProfile(
      id: profile.id,
      fullName: fullName,
      phone: profile.phone,
      email: profile.email,
      gender: gender,
      dateOfBirth: dateOfBirth,
      cnicOrId: cnicOrId ?? profile.cnicOrId,
      emergencyContact: emergencyContact ?? profile.emergencyContact,
    );
    return Result.success(profile);
  }

  @override
  Future<Result<List<SavedPassenger>>> getSavedPassengers() async =>
      Result.success(List.unmodifiable(saved));

  @override
  Future<List<SavedPassenger>> getCachedSavedPassengers() async => saved;

  @override
  Future<Result<SavedPassenger>> createSavedPassenger({
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  }) async {
    createdName = fullName;
    final item = SavedPassenger(
      id: 'sp-${saved.length + 1}',
      fullName: fullName,
      gender: gender,
      age: age,
      cnicOrId: cnicOrId ?? '',
    );
    saved = [...saved, item];
    return Result.success(item);
  }

  @override
  Future<Result<SavedPassenger>> updateSavedPassenger({
    required String id,
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  }) async {
    final updated = SavedPassenger(
      id: id,
      fullName: fullName,
      gender: gender,
      age: age,
      cnicOrId: cnicOrId ?? '',
    );
    saved = [for (final p in saved) p.id == id ? updated : p];
    return Result.success(updated);
  }

  @override
  Future<Result<void>> deleteSavedPassenger(String id) async {
    deletedId = id;
    saved = saved.where((p) => p.id != id).toList();
    return const Result.success(null);
  }
}

class _FakeCancellationsRepo implements CancellationsRepository {
  Result<List<CancellationPolicyTier>> policiesResult = const Result.success([
    CancellationPolicyTier(
      id: '1',
      name: 'Advance Cancellation (>24h)',
      refundPercentage: 90,
      description: 'Refund 90% when cancelled 24h+ before departure.',
    ),
  ]);

  @override
  Future<Result<List<CancellationPolicyTier>>> getPolicies() async =>
      policiesResult;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SpySupportLauncher implements SupportActionLauncher {
  String? launchedPhone;
  String? launchedEmail;

  @override
  Future<bool> launchPhone(String phone) async {
    launchedPhone = phone;
    return true;
  }

  @override
  Future<bool> launchEmail(String email, {String? subject}) async {
    launchedEmail = email;
    return true;
  }
}

class _MethodCaptureAdapter implements HttpClientAdapter {
  final List<String> methods = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    methods.add(options.method);
    if (options.method == 'PATCH') {
      return ResponseBody.fromString(
        '{"detail":"Method \\"PATCH\\" not allowed."}',
        405,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }
    return ResponseBody.fromString(
      '{"id":"u1","full_name":"Ali Updated","gender":"MALE"}',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Module 7 Unit & Repository Tests', () {
    test('UserProfileModel merges O-16 session phone/email & local datasource caches',
        () async {
      final profile = UserProfileModel.fromJson({
        'id': 'u1',
        'full_name': 'Sara Khan',
        'gender': 'FEMALE',
        'cnic_id_number': '35202-1234567-1',
      });
      const sessionUser = AuthUser(
        id: 'u1',
        fullName: 'Sara Khan',
        phone: '+923001234567',
        email: 'sara@example.com',
        role: 'PASSENGER',
      );
      final merged = profile.mergeSessionUser(sessionUser);
      expect(merged.phone, '+923001234567');
      expect(merged.email, 'sara@example.com');

      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final local = ProfileLocalDataSourceImpl(PreferencesService(sp));
      await local.cacheProfile(merged);
      final restored = await local.getCachedProfile();
      expect(restored?.phone, '+923001234567');

      final list = SavedPassengerModel.parseList({
        'saved_passengers': [
          {'id': '1', 'full_name': 'Zain', 'gender': 'MALE', 'age': 22},
        ],
      });
      await local.cacheSavedPassengers(list);
      expect((await local.getCachedSavedPassengers()).single.fullName, 'Zain');

      await local.clearAll();
      expect(await local.getCachedProfile(), isNull);
    });

    test('ProfileRemoteDataSource uses PATCH and falls back to PUT on 405 (O-15)',
        () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
      final adapter = _MethodCaptureAdapter();
      dio.httpClientAdapter = adapter;

      final remote = ProfileRemoteDataSourceImpl(dio);
      final updated = await remote.updateProfile(
        fullName: 'Ali Updated',
        gender: 'MALE',
      );
      expect(adapter.methods, ['PATCH', 'PUT']);
      expect(updated.fullName, 'Ali Updated');
    });
  });

  group('Module 7 Screen & Widget Tests', () {
    Future<void> pumpModule7App(
      WidgetTester tester, {
      required String initialLocation,
      bool authenticated = true,
      _FakeProfileRepo? profileRepo,
      _FakeAuthRepo? authRepo,
      _FakeCancellationsRepo? cancelRepo,
      _SpySupportLauncher? supportLauncher,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final fakeAuth = authRepo ??
          (_FakeAuthRepo()
            ..storedUser = authenticated
                ? const AuthUser(
                    id: 'u1',
                    fullName: 'Sara Khan',
                    phone: '+923001234567',
                    email: 'sara@example.com',
                    gender: 'FEMALE',
                    role: 'PASSENGER',
                  )
                : null);

      final router = GoRouter(
        initialLocation: initialLocation,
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
            path: AppRoutes.more,
            builder: (_, _) => const MoreScreen(),
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (_, _) => const ProfileScreen(),
          ),
          GoRoute(
            path: AppRoutes.editProfile,
            builder: (_, state) => EditProfileScreen(
              initialProfile: state.extra is UserProfile
                  ? state.extra as UserProfile
                  : null,
            ),
          ),
          GoRoute(
            path: AppRoutes.savedPassengers,
            builder: (_, _) => const SavedPassengersScreen(),
          ),
          GoRoute(
            path: AppRoutes.editSavedPassenger,
            builder: (_, state) => EditSavedPassengerScreen(
              existing: state.extra is SavedPassenger
                  ? state.extra as SavedPassenger
                  : null,
            ),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (_, _) => const SettingsScreen(),
          ),
          GoRoute(
            path: AppRoutes.faq,
            builder: (_, _) => const FaqScreen(),
          ),
          GoRoute(
            path: AppRoutes.contactSupport,
            builder: (_, _) => const ContactSupportScreen(),
          ),
          GoRoute(
            path: AppRoutes.termsPolicy,
            builder: (_, _) => const TermsPolicyScreen(),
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
            authRepositoryProvider.overrideWithValue(fakeAuth),
            appVersionProvider.overrideWithValue(const AsyncData('1.0.0')),
            isOnlineProvider.overrideWith((ref) => true),
            profileRepositoryProvider
                .overrideWithValue(profileRepo ?? _FakeProfileRepo()),
            cancellationsRepositoryProvider
                .overrideWithValue(cancelRepo ?? _FakeCancellationsRepo()),
            supportActionLauncherProvider
                .overrideWithValue(supportLauncher ?? _SpySupportLauncher()),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final locale = ref.watch(localeProvider);
              final themeMode = ref.watch(themeModeProvider);
              return MaterialApp.router(
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: themeMode,
                locale: locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'SCR-070 More hides account rows for guests & SCR-054 switches Language to Urdu RTL and Theme',
      (tester) async {
        await pumpModule7App(
          tester,
          initialLocation: AppRoutes.more,
          authenticated: false,
        );

        expect(find.text('Log in'), findsOneWidget);
        expect(find.text('Saved passengers'), findsNothing);

        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Log out'), findsNothing);

        // Switch Language to Urdu -> immediate RTL rebuild
        await tester.tap(find.text('اردو'));
        await tester.pumpAndSettle();
        expect(find.text('ترتیبات'), findsOneWidget);
        final dir = Directionality.of(
          tester.element(find.byType(SettingsScreen)),
        );
        expect(dir, TextDirection.rtl);

        // Switch Theme to Dark
        await tester.tap(find.text('تاریک'));
        await tester.pumpAndSettle();
        final brightness = Theme.of(
          tester.element(find.byType(SettingsScreen)),
        ).brightness;
        expect(brightness, Brightness.dark);
      },
    );

    testWidgets(
      'SCR-050 Profile & SCR-051 Edit Profile merges phone/email, guards D-09, saves & D-08 logs out',
      (tester) async {
        final profileRepo = _FakeProfileRepo();
        final authRepo = _FakeAuthRepo()
          ..storedUser = const AuthUser(
            id: 'u1',
            fullName: 'Sara Khan',
            phone: '+923001234567',
            email: 'sara@example.com',
            gender: 'FEMALE',
            role: 'PASSENGER',
          );

        await pumpModule7App(
          tester,
          initialLocation: AppRoutes.profile,
          profileRepo: profileRepo,
          authRepo: authRepo,
        );

        expect(find.text('+923001234567'), findsOneWidget);
        expect(find.text('sara@example.com'), findsOneWidget);
        expect(find.text('35202-*******-1'), findsOneWidget);

        // Open Edit Profile -> dirty check D-09 -> Keep editing -> Save changes
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextField, 'Sara Khan'),
          'Sara Ahmed',
        );
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);

        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        expect(profileRepo.updateCalled, isTrue);
        expect(find.text('Sara Ahmed'), findsOneWidget);

        // Log out via D-08
        await tester.scrollUntilVisible(
          find.text('Log out'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Log out'));
        await tester.pumpAndSettle();
        expect(find.text('Log out?'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(TextButton, 'Log out'),
          ),
        );
        await tester.pumpAndSettle();
        expect(authRepo.logoutCalled, isTrue);
        expect(find.text('HOME'), findsOneWidget);
      },
    );

    testWidgets(
      'SCR-052 Saved Passengers CRUD & D-10 delete',
      (tester) async {
        final profileRepo = _FakeProfileRepo();
        await pumpModule7App(
          tester,
          initialLocation: AppRoutes.savedPassengers,
          profileRepo: profileRepo,
        );

        expect(find.text('Sara Khan'), findsOneWidget);

        // Add passenger
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'Full name'),
          'Bilal Tariq',
        );
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(profileRepo.createdName, 'Bilal Tariq');
        expect(find.text('Bilal Tariq'), findsOneWidget);

        // Delete Sara Khan via popup menu + D-10 confirmation
        await tester.tap(find.byType(PopupMenuButton<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(find.text('Delete passenger?'), findsOneWidget);
        expect(
          find.text('Remove Sara Khan from saved passengers?'),
          findsOneWidget,
        );
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(TextButton, 'Delete'),
          ),
        );
        await tester.pumpAndSettle();

        expect(profileRepo.deletedId, 'sp-1');
        expect(find.text('Sara Khan'), findsNothing);
      },
    );

    testWidgets(
      'SCR-071 FAQ, SCR-072 Contact Support, & SCR-073 Terms Policy tiers',
      (tester) async {
        final supportLauncher = _SpySupportLauncher();
        final cancelRepo = _FakeCancellationsRepo();

        await pumpModule7App(
          tester,
          initialLocation: AppRoutes.more,
          supportLauncher: supportLauncher,
          cancelRepo: cancelRepo,
        );

        // FAQ
        await tester.tap(find.text('FAQ'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('How long are selected seats held before payment?'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('remain reserved for 10 minutes'),
          findsOneWidget,
        );
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        // Contact Support
        await tester.tap(find.text('Contact support'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Call'));
        await tester.pumpAndSettle();
        expect(supportLauncher.launchedPhone, '+9251111723270');

        await tester.tap(find.widgetWithText(OutlinedButton, 'Email'));
        await tester.pumpAndSettle();
        expect(supportLauncher.launchedEmail, 'support@safarline.pk');

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        // Terms & Refund Policy with live tiers
        await tester.tap(find.text('Terms & Refund Policy'));
        await tester.pumpAndSettle();
        expect(find.text('Booking & Travel Terms'), findsOneWidget);
        expect(find.text('Advance Cancellation (>24h)'), findsOneWidget);
        expect(find.text('90%'), findsOneWidget);

        // Verify graceful fallback when policy API fails (hides table cleanly)
        cancelRepo.policiesResult = const Result.failure(NetworkFailure());
        await pumpModule7App(
          tester,
          initialLocation: AppRoutes.termsPolicy,
          cancelRepo: cancelRepo,
        );
        expect(find.text('Booking & Travel Terms'), findsOneWidget);
        expect(find.text('Advance Cancellation (>24h)'), findsNothing);
      },
    );
  });
}
