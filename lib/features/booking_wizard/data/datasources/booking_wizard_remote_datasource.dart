import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/features/booking_wizard/data/models/booking_created_model.dart';
import 'package:bus_app/features/booking_wizard/data/models/seat_lock_model.dart';
import 'package:bus_app/features/booking_wizard/data/models/seat_map_model.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';

abstract interface class BookingWizardRemoteDataSource {
  Future<SeatMapModel> getSeatMap({
    required String tripId,
    required String fromStopId,
    required String toStopId,
  });

  Future<SeatLockModel> lockSeats({
    required String tripId,
    required String fromStopId,
    required String toStopId,
    required List<String> seatIds,
    required Map<String, String> seatGenders,
    required int lockDurationMinutes,
    required List<SeatItem> selectedSeatDetails,
    String routeLabel = '',
  });

  Future<void> unlockSeats({required String lockToken});

  Future<List<SavedPassengerBriefModel>> getSavedPassengers();

  Future<CouponQuoteModel> validateCoupon({
    required String code,
    required double grossAmount,
    required String passengerPhone,
  });

  Future<BookingCreatedModel> createBooking({
    required String tripId,
    required String lockToken,
    required String fromStopId,
    required String toStopId,
    required String passengerName,
    required String passengerPhone,
    String? passengerEmail,
    String? couponCode,
    required List<PassengerInput> passengers,
    String routeLabel = '',
  });
}

class BookingWizardRemoteDataSourceImpl
    implements BookingWizardRemoteDataSource {
  const BookingWizardRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<SeatMapModel> getSeatMap({
    required String tripId,
    required String fromStopId,
    required String toStopId,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.tripSeatMap(tripId),
        queryParameters: {
          if (fromStopId.isNotEmpty) 'from_stop': fromStopId,
          if (toStopId.isNotEmpty) 'to_stop': toStopId,
        },
      );
      return SeatMapModel.fromJson(
        response.data,
        tripId: tripId,
        fromStopId: fromStopId,
        toStopId: toStopId,
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<SeatLockModel> lockSeats({
    required String tripId,
    required String fromStopId,
    required String toStopId,
    required List<String> seatIds,
    required Map<String, String> seatGenders,
    required int lockDurationMinutes,
    required List<SeatItem> selectedSeatDetails,
    String routeLabel = '',
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.lockSeats,
        data: {
          'trip_id': tripId,
          'from_stop': fromStopId,
          'to_stop': toStopId,
          'seat_ids': seatIds,
          'seat_genders': seatGenders,
          'lock_duration_minutes': lockDurationMinutes,
        },
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return SeatLockModel.fromJson(
        map,
        tripId: tripId,
        fromStopId: fromStopId,
        toStopId: toStopId,
        seatGenders: seatGenders,
        selectedSeats: selectedSeatDetails,
        routeLabel: routeLabel,
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<void> unlockSeats({required String lockToken}) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.unlockSeats,
        data: {'lock_token': lockToken},
      );
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<List<SavedPassengerBriefModel>> getSavedPassengers() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.savedPassengers);
      final raw = response.data;
      List<dynamic> list = const [];
      if (raw is List) {
        list = raw;
      } else if (raw is Map<String, dynamic>) {
        final candidate =
            raw['results'] ?? raw['saved_passengers'] ?? raw['passengers'];
        if (candidate is List) list = candidate;
      }
      return list
          .whereType<Map<String, dynamic>>()
          .map(SavedPassengerBriefModel.fromJson)
          .toList(growable: false);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<CouponQuoteModel> validateCoupon({
    required String code,
    required double grossAmount,
    required String passengerPhone,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.validateCoupon,
        data: {
          'code': code,
          'gross_amount': grossAmount.toStringAsFixed(2),
          'passenger_phone': passengerPhone,
        },
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return CouponQuoteModel.fromJson(map, code: code);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<BookingCreatedModel> createBooking({
    required String tripId,
    required String lockToken,
    required String fromStopId,
    required String toStopId,
    required String passengerName,
    required String passengerPhone,
    String? passengerEmail,
    String? couponCode,
    required List<PassengerInput> passengers,
    String routeLabel = '',
  }) async {
    try {
      final payload = <String, dynamic>{
        'trip_id': tripId,
        'lock_token': lockToken,
        'from_stop': fromStopId,
        'to_stop': toStopId,
        'passenger_name': passengerName,
        'passenger_phone': passengerPhone,
        if (passengerEmail != null && passengerEmail.isNotEmpty)
          'passenger_email': passengerEmail,
        // CD-01: Stripe is the only payment method in v1.
        'payment_method': AppConstants.paymentMethodStripe,
        if (couponCode != null && couponCode.isNotEmpty)
          'coupon_code': couponCode,
        'passengers': passengers
            .map(
              (p) => {
                'seat_id': p.seatId,
                'passenger_name': p.passengerName,
                'gender': p.gender.toUpperCase(),
                if (p.age != null) 'age': p.age,
                if (p.cnicOrId.isNotEmpty) 'cnic_or_id': p.cnicOrId,
              },
            )
            .toList(growable: false),
      };

      final response = await _dio.post<dynamic>(
        ApiEndpoints.createBooking,
        data: payload,
      );
      final map = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : const <String, dynamic>{};
      return BookingCreatedModel.fromJson(map, routeLabel: routeLabel);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }
}
