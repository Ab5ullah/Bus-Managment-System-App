import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/auth/domain/entities/auth_session.dart';
import 'package:bus_app/features/auth/domain/repositories/auth_repository.dart';

class LoginUseCase {
  const LoginUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthSession>> call({
    required String identifier,
    required String password,
  }) {
    return _repository.login(
      identifier: identifier.trim(),
      password: password,
    );
  }
}

class RegisterUseCase {
  const RegisterUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthUserResult>> call({
    required String fullName,
    required String phone,
    String? email,
    required String gender,
    required String password,
  }) async {
    final result = await _repository.register(
      fullName: fullName.trim(),
      phone: phone,
      email: email?.trim().isEmpty == true ? null : email?.trim(),
      gender: gender,
      password: password,
    );
    return result.map((user) => AuthUserResult(phone: user.phone));
  }
}

class AuthUserResult {
  const AuthUserResult({required this.phone});
  final String phone;
}

class VerifyOtpUseCase {
  const VerifyOtpUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<String>> call({
    required String identifier,
    required String otpCode,
    String purpose = 'REGISTRATION',
  }) {
    return _repository.verifyOtp(
      identifier: identifier.trim(),
      otpCode: otpCode.trim(),
      purpose: purpose,
    );
  }
}

class ResendOtpUseCase {
  const ResendOtpUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<int>> call({
    required String identifier,
    String purpose = 'REGISTRATION',
  }) {
    return _repository.resendOtp(
      identifier: identifier.trim(),
      purpose: purpose,
    );
  }
}

class RequestPasswordResetUseCase {
  const RequestPasswordResetUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<String>> call({required String identifier}) {
    return _repository.requestPasswordReset(identifier: identifier.trim());
  }
}

class ConfirmPasswordResetUseCase {
  const ConfirmPasswordResetUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<String>> call({
    required String identifier,
    required String otpCode,
    required String newPassword,
  }) {
    return _repository.confirmPasswordReset(
      identifier: identifier.trim(),
      otpCode: otpCode.trim(),
      newPassword: newPassword,
    );
  }
}

class LogoutUseCase {
  const LogoutUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.logout();
}
