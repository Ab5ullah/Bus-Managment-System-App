import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/features/auth/data/models/auth_session_model.dart';
import 'package:bus_app/features/auth/data/models/auth_user_model.dart';

abstract interface class AuthRemoteDataSource {
  Future<AuthSessionModel> login({
    required String identifier,
    required String password,
  });

  Future<AuthUserModel> register({
    required String fullName,
    required String phone,
    String? email,
    required String gender,
    required String password,
  });

  Future<String> verifyOtp({
    required String identifier,
    required String otpCode,
    required String purpose,
  });

  Future<int> resendOtp({
    required String identifier,
    required String purpose,
  });

  Future<String> requestPasswordReset({required String identifier});

  Future<String> confirmPasswordReset({
    required String identifier,
    required String otpCode,
    required String newPassword,
  });

  Future<void> logout({required String refreshToken});
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<AuthSessionModel> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.login,
        data: {
          'identifier': identifier,
          'password': password,
        },
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return AuthSessionModel.fromJson(data);
      }
      throw ApiEnvelopeInterceptor.mapDioException(
        DioException(
          requestOptions: response.requestOptions,
          response: response,
        ),
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<AuthUserModel> register({
    required String fullName,
    required String phone,
    String? email,
    required String gender,
    required String password,
  }) async {
    try {
      // CD-03: Role is strictly fixed to PASSENGER on customer registration.
      final payload = <String, dynamic>{
        'full_name': fullName,
        'phone': phone,
        if (email != null && email.isNotEmpty) 'email': email,
        'gender': gender.toUpperCase(),
        'password': password,
        'role': AppConstants.customerRole,
      };
      final response = await _dio.post<dynamic>(
        ApiEndpoints.register,
        data: payload,
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        // Never read or expose `otp_debug` in UI (SCR-011 security note).
        final userJson = data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : data;
        final model = AuthUserModel.fromJson(userJson);
        if (model.phone.isEmpty) {
          return AuthUserModel(
            id: model.id,
            fullName: model.fullName.isEmpty ? fullName : model.fullName,
            phone: phone,
            role: AppConstants.customerRole,
            email: email,
            gender: gender.toUpperCase(),
            isVerified: false,
          );
        }
        return model;
      }
      return AuthUserModel(
        id: '',
        fullName: fullName,
        phone: phone,
        role: AppConstants.customerRole,
        email: email,
        gender: gender.toUpperCase(),
        isVerified: false,
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<String> verifyOtp({
    required String identifier,
    required String otpCode,
    required String purpose,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.verifyOtp,
        data: {
          'identifier': identifier,
          'otp_code': otpCode,
          'purpose': purpose,
        },
      );
      return response.extra['apiMessage']?.toString() ??
          'OTP verified successfully. Account is now active.';
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<int> resendOtp({
    required String identifier,
    required String purpose,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.resendOtp,
        data: {
          'identifier': identifier,
          'purpose': purpose,
        },
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        // Never expose `otp_preview` in UI.
        final rawCooldown = data['cooldown_seconds'];
        if (rawCooldown is num) return rawCooldown.toInt();
        final parsed = int.tryParse(rawCooldown?.toString() ?? '');
        if (parsed != null && parsed > 0) return parsed;
      }
      return AppConstants.otpResendCooldownSeconds;
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<String> requestPasswordReset({required String identifier}) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.passwordResetRequest,
        data: {'identifier': identifier},
      );
      return response.extra['apiMessage']?.toString() ??
          'Password reset OTP dispatched.';
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<String> confirmPasswordReset({
    required String identifier,
    required String otpCode,
    required String newPassword,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.passwordResetConfirm,
        data: {
          'identifier': identifier,
          'otp_code': otpCode,
          'new_password': newPassword,
        },
      );
      return response.extra['apiMessage']?.toString() ??
          'Password reset successful.';
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<void> logout({required String refreshToken}) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.logout,
        data: {'refresh': refreshToken},
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }
}
