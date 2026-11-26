import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_lock.dart';

abstract interface class BookingWizardRepository {
  Future<Result<SeatMapData>> getSeatMap({
    required String tripId,
    required String fromStopId,
    required String toStopId,
  });

  Future<Result<SeatLock>> lockSeats({
    required String tripId,
    required String fromStopId,
    required String toStopId,
    required List<String> seatIds,
    required Map<String, String> seatGenders,
    required int lockDurationMinutes,
    required List<SeatItem> selectedSeatDetails,
    String routeLabel = '',
  });

  Future<Result<void>> unlockSeats({required String lockToken});

  Future<Result<List<SavedPassengerBrief>>> getSavedPassengers();

  Future<Result<CouponQuote>> validateCoupon({
    required String code,
    required double grossAmount,
    required String passengerPhone,
  });

  Future<Result<BookingCreated>> createBooking({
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
