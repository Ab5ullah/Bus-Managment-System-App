import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:bus_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:bus_app/features/auth/data/models/auth_user_model.dart';
import 'package:bus_app/features/auth/domain/entities/auth_session.dart';
import 'package:bus_app/features/auth/domain/entities/auth_user.dart';
import 'package:bus_app/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required AuthLocalDataSource localDataSource,
  })  : _remote = remoteDataSource,
        _local = localDataSource;

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  @override
  Future<Result<AuthSession>> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final session = await _remote.login(
        identifier: identifier,
        password: password,
      );

      // CD-03: Reject non-customer accounts immediately and never keep tokens.
      if (!session.user.isCustomerRole) {
        await _local.clearSession();
        return const Result.failure(
          AuthFailure(
            message: "This account can't be used in the SafarLine app.",
            code: 'NON_CUSTOMER_ROLE',
            statusCode: 403,
          ),
        );
      }

      // Spec Section 1.4 / SCR-010: Unverified customers cannot log in until OTP is verified.
      if (!session.user.isVerified) {
        await _local.clearSession();
        final otpIdentifier = session.user.phone.isNotEmpty
            ? session.user.phone
            : (session.user.email ?? identifier);
        return Result.failure(
          AuthFailure(
            message: 'Your account is not verified yet.',
            code: 'ACCOUNT_NOT_VERIFIED',
            statusCode: 403,
            details: {'identifier': otpIdentifier},
          ),
        );
      }

      await _local.saveSession(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
        user: session.user as AuthUserModel,
      );

      return Result.success(session);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<AuthUser>> register({
    required String fullName,
    required String phone,
    String? email,
    required String gender,
    required String password,
  }) async {
    try {
      final user = await _remote.register(
        fullName: fullName,
        phone: phone,
        email: email,
        gender: gender,
        password: password,
      );
      return Result.success(user);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<String>> verifyOtp({
    required String identifier,
    required String otpCode,
    String purpose = 'REGISTRATION',
  }) async {
    try {
      final msg = await _remote.verifyOtp(
        identifier: identifier,
        otpCode: otpCode,
        purpose: purpose,
      );
      return Result.success(msg);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<int>> resendOtp({
    required String identifier,
    String purpose = 'REGISTRATION',
  }) async {
    try {
      final cooldown = await _remote.resendOtp(
        identifier: identifier,
        purpose: purpose,
      );
      return Result.success(cooldown);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<String>> requestPasswordReset({
    required String identifier,
  }) async {
    try {
      final msg = await _remote.requestPasswordReset(identifier: identifier);
      return Result.success(msg);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<String>> confirmPasswordReset({
    required String identifier,
    required String otpCode,
    required String newPassword,
  }) async {
    try {
      final msg = await _remote.confirmPasswordReset(
        identifier: identifier,
        otpCode: otpCode,
        newPassword: newPassword,
      );
      return Result.success(msg);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<void> logout() async {
    try {
      final refresh = await _local.getRefreshToken();
      if (refresh != null && refresh.isNotEmpty) {
        await _remote.logout(refreshToken: refresh);
      }
    } catch (_) {
      // Spec Section 7.13: Clear local tokens even if the logout request fails.
    } finally {
      await _local.clearSession();
    }
  }

  @override
  Future<AuthUser?> getStoredUser() => _local.getStoredUser();

  @override
  Future<void> clearLocalSession() => _local.clearSession();
}
