import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/search/data/models/active_lock_summary_model.dart';
import 'package:bus_app/features/search/data/models/popular_route_model.dart';
import 'package:bus_app/features/search/data/models/trip_summary_model.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';

abstract interface class SearchRemoteDataSource {
  Future<List<PopularRouteModel>> getPopularRoutes();
  Future<TripSearchPageModel> searchTrips(SearchTripsQuery query);
  Future<ActiveLockSummaryModel?> getActiveLock();
}

class SearchRemoteDataSourceImpl implements SearchRemoteDataSource {
  const SearchRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<PopularRouteModel>> getPopularRoutes() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.popularRoutes);
      final data = response.data;
      List<dynamic>? list;
      if (data is List) {
        list = data;
      } else if (data is Map<String, dynamic>) {
        final candidate =
            data['popular_routes'] ?? data['routes'] ?? data['results'];
        if (candidate is List) list = candidate;
      }
      if (list == null) return const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(PopularRouteModel.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<TripSearchPageModel> searchTrips(SearchTripsQuery query) async {
    try {
      final params = <String, dynamic>{
        'origin': query.origin,
        'destination': query.destination,
        'sort_by': query.sortBy.apiValue,
        'page': query.page,
        'page_size': query.pageSize,
        if (query.date != null) 'date': DateTimeUtils.formatApiDate(query.date!),
        if (query.busType != null) 'bus_type': query.busType!.apiValue,
        if (query.departureWindow != null)
          'departure_window': query.departureWindow!.apiValue,
        if (query.maxPrice != null)
          'max_price': query.maxPrice!.toStringAsFixed(0),
      };

      final response = await _dio.get<dynamic>(
        ApiEndpoints.searchTrips,
        queryParameters: params,
      );

      return TripSearchPageModel.fromJson(
        response.data,
        requestedPage: query.page,
        pageSize: query.pageSize,
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<ActiveLockSummaryModel?> getActiveLock() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.activeLock);
      return ActiveLockSummaryModel.tryFromJson(response.data);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 || status == 204) {
        return null;
      }
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }
}
