import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/features/cancellations/data/models/cancellation_models.dart';

abstract interface class CancellationsRemoteDataSource {
  Future<List<CancellationPolicyTierModel>> getPolicies();

  Future<RefundEstimateModel> estimateRefund({
    required String pnr,
    List<String> seatIds = const [],
  });

  Future<CancellationResultModel> cancelBooking({
    required String pnr,
    String reason = '',
  });

  Future<CancellationResultModel> cancelSeats({
    required String pnr,
    required List<String> seatIds,
    String reason = '',
  });

  Future<List<RefundRecordModel>> getRefundHistory(String pnr);
}

class CancellationsRemoteDataSourceImpl
    implements CancellationsRemoteDataSource {
  CancellationsRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<CancellationPolicyTierModel>> getPolicies() async {
    try {
      final response =
          await _dio.get<dynamic>(ApiEndpoints.cancellationPolicies);
      return CancellationPolicyTierModel.parseList(response.data);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<RefundEstimateModel> estimateRefund({
    required String pnr,
    List<String> seatIds = const [],
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.cancellationEstimate,
        data: {
          'pnr': pnr,
          'seat_ids': seatIds,
        },
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return RefundEstimateModel.fromJson(
        map,
        fallbackPnr: pnr,
        fallbackSeatIds: seatIds,
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<CancellationResultModel> cancelBooking({
    required String pnr,
    String reason = '',
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.cancelBooking,
        data: {
          'pnr': pnr,
          if (reason.trim().isNotEmpty) 'reason': reason.trim(),
        },
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return CancellationResultModel.fromJson(map, fallbackPnr: pnr);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<CancellationResultModel> cancelSeats({
    required String pnr,
    required List<String> seatIds,
    String reason = '',
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.cancelSeats,
        data: {
          'pnr': pnr,
          'seat_ids': seatIds,
          if (reason.trim().isNotEmpty) 'reason': reason.trim(),
        },
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return CancellationResultModel.fromJson(map, fallbackPnr: pnr);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<List<RefundRecordModel>> getRefundHistory(String pnr) async {
    try {
      final response =
          await _dio.get<dynamic>(ApiEndpoints.refundsByBooking(pnr));
      return RefundRecordModel.parseList(response.data, fallbackPnr: pnr);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }
}
