import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:bus_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:bus_app/features/auth/data/models/auth_session_model.dart';
import 'package:bus_app/features/auth/data/models/auth_user_model.dart';
import 'package:bus_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/bootstrap/presentation/providers/bootstrap_provider.dart';

class _FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  AuthSessionModel? loginResponse;
  Object? loginError;
  AuthUserModel? registerResponse;
  String? registeredPhone;
  String? logoutRefreshArg;
  bool throwOnLogout = false;

  @override
  Future<AuthSessionModel> login({
    required String identifier,
    required String password,
  }) async {
    if (loginError != null) throw loginError!;
    return loginResponse!;
  }

  @override
  Future<AuthUserModel> register({
    required String fullName,
    required String phone,
    String? email,
    required String gender,
    required String password,
  }) async {
    registeredPhone = phone;
    return registerResponse!;
  }

  @override
  Future<String> verifyOtp({
    required String identifier,
    required String otpCode,
    required String purpose,
  }) async =>
      'OTP verified successfully. Account is now active.';

  Result<int>? resendOtpOutcome;
  Object? resendOtpError;
  String? lastResendPurpose;

  @override
  Future<int> resendOtp({
    required String identifier,
    required String purpose,
  }) async {
    lastResendPurpose = purpose;
    if (resendOtpError != null) throw resendOtpError!;
    return resendOtpOutcome?.dataOrNull ?? 60;
  }

  @override
  Future<String> requestPasswordReset({required String identifier}) async =>
      'Password reset OTP dispatched.';

  @override
  Future<String> confirmPasswordReset({
    required String identifier,
    required String otpCode,
    required String newPassword,
  }) async =>
      'Password reset successful.';

  @override
  Future<void> logout({required String refreshToken}) async {
    logoutRefreshArg = refreshToken;
    if (throwOnLogout) throw const NetworkException();
  }
}

class _FakeAuthLocalDataSource implements AuthLocalDataSource {
  String? savedAccess;
  String? savedRefresh;
  AuthUserModel? savedUser;
  bool cleared = false;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required AuthUserModel user,
  }) async {
    savedAccess = accessToken;
    savedRefresh = refreshToken;
    savedUser = user;
  }

  @override
  Future<AuthUserModel?> getStoredUser() async => savedUser;

  @override
  Future<String?> getRefreshToken() async => savedRefresh;

  @override
  Future<void> clearSession() async {
    cleared = true;
    savedAccess = null;
    savedRefresh = null;
    savedUser = null;
  }
}

void main() {
  late _FakeAuthRemoteDataSource remote;
  late _FakeAuthLocalDataSource local;
  late AuthRepositoryImpl repo;

  setUp(() {
    remote = _FakeAuthRemoteDataSource();
    local = _FakeAuthLocalDataSource();
    repo = AuthRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
    );
  });

  group('AuthSessionModel O-04 dual shape parsing', () {
    test('parses nested tokens object ([PM] shape)', () {
      final session = AuthSessionModel.fromJson({
        'tokens': {'access': 'acc-1', 'refresh': 'ref-1'},
        'user': {
          'id': 'u1',
          'full_name': 'Sara Khan',
          'phone': '+923001234567',
          'role': 'PASSENGER',
        },
      });
      expect(session.accessToken, 'acc-1');
      expect(session.refreshToken, 'ref-1');
      expect(session.user.initials, 'SK');
      expect(session.user.isCustomerRole, isTrue);
    });

    test('parses top-level access/refresh ([BP] shape)', () {
      final session = AuthSessionModel.fromJson({
        'access': 'acc-2',
        'refresh': 'ref-2',
        'user': {
          'id': 'u2',
          'full_name': 'Ali Raza',
          'phone': '+923009876543',
          'role': 'CUSTOMER',
        },
      });
      expect(session.accessToken, 'acc-2');
      expect(session.refreshToken, 'ref-2');
      expect(session.user.isCustomerRole, isTrue);
    });
  });

  group('AuthRepositoryImpl', () {
    test('stores tokens and user for PASSENGER login', () async {
      remote.loginResponse = const AuthSessionModel(
        accessToken: 'acc',
        refreshToken: 'ref',
        user: AuthUserModel(
          id: 'u1',
          fullName: 'Sara Khan',
          phone: '+923001234567',
          role: 'PASSENGER',
        ),
      );

      final result = await repo.login(
        identifier: '+923001234567',
        password: 'Password1',
      );

      expect(result.isSuccess, isTrue);
      expect(local.savedAccess, 'acc');
      expect(local.savedRefresh, 'ref');
      expect(local.savedUser?.fullName, 'Sara Khan');
    });

    test('rejects non-customer staff role and clears tokens (CD-03 / TC-32)',
        () async {
      remote.loginResponse = const AuthSessionModel(
        accessToken: 'staff-acc',
        refreshToken: 'staff-ref',
        user: AuthUserModel(
          id: 's1',
          fullName: 'Conductor One',
          phone: '+923001112233',
          role: 'CONDUCTOR',
        ),
      );

      final result = await repo.login(
        identifier: '+923001112233',
        password: 'Password1',
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull, isA<AuthFailure>());
      expect(result.failureOrNull?.code, 'NON_CUSTOMER_ROLE');
      expect(local.cleared, isTrue);
      expect(local.savedAccess, isNull);
    });

    test('blocks unverified customer login (is_verified=false) and clears tokens',
        () async {
      remote.loginResponse = AuthSessionModel.fromJson({
        'user': {
          'id': 'u9',
          'phone': '03144123911',
          'email': null,
          'role': 'PASSENGER',
          'is_verified': false,
        },
        'profile': {
          'full_name': 'Abdullah',
          'gender': 'MALE',
        },
        'tokens': {
          'access': 'unverified-acc',
          'refresh': 'unverified-ref',
        },
      });

      final result = await repo.login(
        identifier: '03144123911',
        password: 'Password1',
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull, isA<AuthFailure>());
      expect(result.failureOrNull?.code, 'ACCOUNT_NOT_VERIFIED');
      expect(result.failureOrNull?.fieldError('identifier'), '03144123911');
      expect(local.cleared, isTrue);
      expect(local.savedAccess, isNull);
    });

    test('clears local session on logout even when remote API fails', () async {
      local.savedAccess = 'acc';
      local.savedRefresh = 'ref';
      remote.throwOnLogout = true;

      await repo.logout();

      expect(remote.logoutRefreshArg, 'ref');
      expect(local.cleared, isTrue);
      expect(local.savedAccess, isNull);
    });

    test('resendOtp returns server cooldown and forwards purpose', () async {
      remote.resendOtpOutcome = const Result.success(60);

      final result = await repo.resendOtp(
        identifier: '+923001234567',
        purpose: 'REGISTRATION',
      );

      expect(result.isSuccess, isTrue);
      expect(result.dataOrNull, 60);
      expect(remote.lastResendPurpose, 'REGISTRATION');
    });

    test('resendOtp maps backend cooldown/verified validation errors', () async {
      remote.resendOtpError = const ServerException(
        message: 'Validation error',
        statusCode: 400,
        details: {
          'identifier': ['This account is already verified.'],
        },
      );

      final result = await repo.resendOtp(
        identifier: '+923001234567',
        purpose: 'REGISTRATION',
      );

      expect(result.isFailure, isTrue);
      expect(
        result.failureOrNull?.fieldError('identifier'),
        'This account is already verified.',
      );
    });
  });

  group('AuthSessionNotifier', () {
    test(
        'restores authenticated session when hasInitialSessionProvider flips true after initial read',
        () async {
      final remote = _FakeAuthRemoteDataSource();
      final local = _FakeAuthLocalDataSource()
        ..savedAccess = 'acc'
        ..savedRefresh = 'ref'
        ..savedUser = const AuthUserModel(
          id: 'u1',
          fullName: 'Sara Khan',
          phone: '+923001234567',
          role: 'PASSENGER',
        );
      final repo = AuthRepositoryImpl(
        remoteDataSource: remote,
        localDataSource: local,
      );

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      // Simulate GoRouter reading authSessionProvider before bootstrap finishes.
      expect(container.read(authSessionProvider).isAuthenticated, isFalse);

      // Simulate BootstrapController finishing silent token refresh.
      container.read(hasInitialSessionProvider.notifier).setAuthenticated(true);

      expect(container.read(authSessionProvider).isAuthenticated, isTrue);

      await Future<void>.delayed(Duration.zero);

      final restored = container.read(authSessionProvider);
      expect(restored.isAuthenticated, isTrue);
      expect(restored.user?.fullName, 'Sara Khan');
    });

    test('setAuthenticated preserves user when updating hasInitialSessionProvider',
        () async {
      final remote = _FakeAuthRemoteDataSource();
      final local = _FakeAuthLocalDataSource();
      final repo = AuthRepositoryImpl(
        remoteDataSource: remote,
        localDataSource: local,
      );

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      const session = AuthSessionModel(
        accessToken: 'acc',
        refreshToken: 'ref',
        user: AuthUserModel(
          id: 'u2',
          fullName: 'Ali Raza',
          phone: '+923009876543',
          role: 'PASSENGER',
        ),
      );

      container.read(authSessionProvider.notifier).setAuthenticated(session);
      await Future<void>.delayed(Duration.zero);

      final current = container.read(authSessionProvider);
      expect(current.isAuthenticated, isTrue);
      expect(current.user?.fullName, 'Ali Raza');
    });
  });
}
