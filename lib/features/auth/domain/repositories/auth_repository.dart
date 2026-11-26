import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/auth/domain/entities/auth_session.dart';
import 'package:bus_app/features/auth/domain/entities/auth_user.dart';

abstract interface class AuthRepository {
  Future<Result<AuthSession>> login({
    required String identifier,
    required String password,
  });

  Future<Result<AuthUser>> register({
    required String fullName,
    required String phone,
    String? email,
    required String gender,
    required String password,
  });

  Future<Result<String>> verifyOtp({
    required String identifier,
    required String otpCode,
    String purpose = 'REGISTRATION',
  });

  Future<Result<int>> resendOtp({
    required String identifier,
    String purpose = 'REGISTRATION',
  });

  Future<Result<String>> requestPasswordReset({
    required String identifier,
  });

  Future<Result<String>> confirmPasswordReset({
    required String identifier,
    required String otpCode,
    required String newPassword,
  });

  Future<void> logout();

  Future<AuthUser?> getStoredUser();

  Future<void> clearLocalSession();
}
