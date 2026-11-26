import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/features/bootstrap/data/models/app_config_model.dart';

abstract interface class BootstrapRemoteDataSource {
  Future<AppConfigModel> fetchAppConfig();
  Future<({String access, String refresh})?> refreshTokens(
    String refreshToken,
  );
}

class BootstrapRemoteDataSourceImpl implements BootstrapRemoteDataSource {
  const BootstrapRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<AppConfigModel> fetchAppConfig() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.appConfig);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return AppConfigModel.fromJson(data);
      }
      return AppConfigModel.fromJson(const <String, dynamic>{});
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<({String access, String refresh})?> refreshTokens(
    String refreshToken,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.refreshToken,
        data: {'refresh': refreshToken},
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final access = data['access']?.toString();
        if (access != null && access.isNotEmpty) {
          final refresh = data['refresh']?.toString() ?? refreshToken;
          return (access: access, refresh: refresh);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
