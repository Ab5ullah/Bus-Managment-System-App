import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/features/routes/data/models/route_model.dart';
import 'package:bus_app/features/routes/data/models/terminal_model.dart';

abstract interface class RoutesRemoteDataSource {
  Future<List<TerminalModel>> getTerminals({
    required int page,
    required int pageSize,
    String? search,
  });

  Future<List<RouteSummaryModel>> getRoutes({
    required int page,
    required int pageSize,
  });

  Future<RouteDetailModel> getRouteDetail(String routeId);
}

class RoutesRemoteDataSourceImpl implements RoutesRemoteDataSource {
  const RoutesRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<TerminalModel>> getTerminals({
    required int page,
    required int pageSize,
    String? search,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.terminals,
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
        },
      );
      final items = _extractList(response.data, ['results', 'terminals', 'items']);
      return items.map(TerminalModel.fromJson).toList(growable: false);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<List<RouteSummaryModel>> getRoutes({
    required int page,
    required int pageSize,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.routes,
        queryParameters: {
          'page': page,
          'page_size': pageSize,
        },
      );
      final items = _extractList(response.data, ['results', 'routes', 'items']);
      return items.map(RouteSummaryModel.fromJson).toList(growable: false);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<RouteDetailModel> getRouteDetail(String routeId) async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.routeById(routeId));
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return RouteDetailModel.fromJson(data);
      }
      return RouteDetailModel.fromJson(const <String, dynamic>{});
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  static List<Map<String, dynamic>> _extractList(
    dynamic raw,
    List<String> keys,
  ) {
    List<dynamic>? list;
    if (raw is List) {
      list = raw;
    } else if (raw is Map<String, dynamic>) {
      for (final key in keys) {
        if (raw[key] is List) {
          list = raw[key] as List;
          break;
        }
      }
    }
    if (list == null) return const [];
    return list.whereType<Map<String, dynamic>>().toList(growable: false);
  }
}
