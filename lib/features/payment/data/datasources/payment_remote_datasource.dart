import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/features/payment/data/models/payment_models.dart';

abstract interface class PaymentRemoteDataSource {
  Future<PaymentInitiationModel> initiatePayment({required String pnr});

  Future<PaymentVerificationModel> verifyStripeSession({
    required String sessionId,
    String? pnr,
  });

  Future<PaymentVerificationModel> confirmMockPayment({
    required String pnr,
    String status = 'SUCCESS',
  });

  Future<BookingPaymentSnapshotModel> getBookingStatus(String pnr);

  Future<List<PaymentRecordModel>> getPaymentsByBooking(String pnr);

  Future<PaymentReceiptModel> getPaymentReceipt(String receiptNumber);

  Future<void> cancelPendingBooking({
    required String pnr,
    required String reason,
  });
}

class PaymentRemoteDataSourceImpl implements PaymentRemoteDataSource {
  PaymentRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<PaymentInitiationModel> initiatePayment({required String pnr}) async {
    try {
      final encodedPnr = Uri.encodeQueryComponent(pnr);
      final successUrl = '${AppConstants.checkoutSuccessUrl}&pnr=$encodedPnr';
      final cancelUrl = '${AppConstants.checkoutCancelUrl}&pnr=$encodedPnr';

      final response = await _dio.post<dynamic>(
        ApiEndpoints.initiatePayment,
        data: {
          'pnr': pnr,
          'payment_method': AppConstants.paymentMethodStripe,
          'success_url': successUrl,
          'cancel_url': cancelUrl,
        },
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return PaymentInitiationModel.fromJson(map, fallbackPnr: pnr);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<PaymentVerificationModel> verifyStripeSession({
    required String sessionId,
    String? pnr,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.verifyStripeSession,
        data: {
          'session_id': sessionId,
          if (pnr != null && pnr.isNotEmpty) 'pnr': pnr,
        },
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return PaymentVerificationModel.fromJson(
        map,
        fallbackPnr: pnr ?? '',
        fallbackSessionId: sessionId,
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<PaymentVerificationModel> confirmMockPayment({
    required String pnr,
    String status = 'SUCCESS',
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.confirmMockPayment,
        data: {
          'pnr': pnr,
          'status': status,
        },
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return PaymentVerificationModel.fromJson(map, fallbackPnr: pnr);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<BookingPaymentSnapshotModel> getBookingStatus(String pnr) async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.bookingByPnr(pnr));
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return BookingPaymentSnapshotModel.fromJson(map, fallbackPnr: pnr);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<List<PaymentRecordModel>> getPaymentsByBooking(String pnr) async {
    try {
      final response =
          await _dio.get<dynamic>(ApiEndpoints.paymentsByBooking(pnr));
      return PaymentRecordModel.parseList(response.data, fallbackPnr: pnr);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<PaymentReceiptModel> getPaymentReceipt(String receiptNumber) async {
    try {
      final response =
          await _dio.get<dynamic>(ApiEndpoints.paymentReceipt(receiptNumber));
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return PaymentReceiptModel.fromJson(
        map,
        fallbackReceiptNumber: receiptNumber,
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<void> cancelPendingBooking({
    required String pnr,
    required String reason,
  }) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.cancelBooking,
        data: {
          'pnr': pnr,
          'reason': reason,
        },
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }
}
