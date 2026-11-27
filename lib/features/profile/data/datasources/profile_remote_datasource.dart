import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/profile/data/models/profile_models.dart';

abstract interface class ProfileRemoteDataSource {
  Future<UserProfileModel> getProfile();

  Future<UserProfileModel> updateProfile({
    required String fullName,
    required String gender,
    DateTime? dateOfBirth,
    String? cnicOrId,
    String? emergencyContact,
  });

  Future<List<SavedPassengerModel>> getSavedPassengers();

  Future<SavedPassengerModel> createSavedPassenger({
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  });

  Future<SavedPassengerModel> updateSavedPassenger({
    required String id,
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  });

  Future<void> deleteSavedPassenger(String id);
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  ProfileRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<UserProfileModel> getProfile() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.profile);
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return UserProfileModel.fromJson(map);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<UserProfileModel> updateProfile({
    required String fullName,
    required String gender,
    DateTime? dateOfBirth,
    String? cnicOrId,
    String? emergencyContact,
  }) async {
    final payload = <String, dynamic>{
      'full_name': fullName.trim(),
      'gender': gender.trim().toUpperCase(),
      'date_of_birth':
          dateOfBirth == null ? null : DateTimeUtils.formatApiDate(dateOfBirth),
      'cnic_id_number': (cnicOrId ?? '').trim(),
      'emergency_contact': (emergencyContact ?? '').trim(),
    };

    try {
      final response = await _dio.patch<dynamic>(
        ApiEndpoints.profile,
        data: payload,
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return UserProfileModel.fromJson(map);
    } on DioException catch (e) {
      // Defensive fallback per O-15 if backend expects PUT instead of PATCH.
      if (e.response?.statusCode == 405) {
        try {
          final putResp = await _dio.put<dynamic>(
            ApiEndpoints.profile,
            data: payload,
          );
          final map = putResp.data is Map<String, dynamic>
              ? putResp.data as Map<String, dynamic>
              : const <String, dynamic>{};
          return UserProfileModel.fromJson(map);
        } on DioException catch (putErr) {
          throw ApiEnvelopeInterceptor.mapDioException(putErr);
        }
      }
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<List<SavedPassengerModel>> getSavedPassengers() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.savedPassengers);
      return SavedPassengerModel.parseList(response.data);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<SavedPassengerModel> createSavedPassenger({
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.savedPassengers,
        data: {
          'full_name': fullName.trim(),
          'gender': gender.trim().toUpperCase(),
          'age': ?age,
          if (cnicOrId != null && cnicOrId.trim().isNotEmpty)
            'cnic_id_number': cnicOrId.trim(),
        },
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return SavedPassengerModel.fromJson(map);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<SavedPassengerModel> updateSavedPassenger({
    required String id,
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  }) async {
    try {
      final response = await _dio.patch<dynamic>(
        ApiEndpoints.savedPassengerById(id),
        data: {
          'full_name': fullName.trim(),
          'gender': gender.trim().toUpperCase(),
          'age': age,
          'cnic_id_number': (cnicOrId ?? '').trim(),
        },
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return SavedPassengerModel.fromJson(map);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<void> deleteSavedPassenger(String id) async {
    try {
      await _dio.delete<dynamic>(ApiEndpoints.savedPassengerById(id));
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }
}
