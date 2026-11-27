import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/features/bookings/data/models/booking_models.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';

abstract interface class BookingsRemoteDataSource {
  Future<PaginatedBookings> getMyBookings({
    int page = 1,
    int pageSize = AppConstants.defaultPageSize,
  });

  Future<BookingDetailModel> getBookingDetail(String pnr);
}

class BookingsRemoteDataSourceImpl implements BookingsRemoteDataSource {
  BookingsRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<PaginatedBookings> getMyBookings({
    int page = 1,
    int pageSize = AppConstants.defaultPageSize,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.bookings,
        queryParameters: {
          'page': page,
          'page_size': pageSize,
        },
      );
      return BookingSummaryModel.parsePaginated(
        response.data,
        requestedPage: page,
        requestedPageSize: pageSize,
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<BookingDetailModel> getBookingDetail(String pnr) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.bookingByPnr(pnr.trim().toUpperCase()),
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return BookingDetailModel.fromJson(map);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }
}
