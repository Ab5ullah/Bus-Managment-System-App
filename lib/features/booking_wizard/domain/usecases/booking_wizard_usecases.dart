import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_lock.dart';
import 'package:bus_app/features/booking_wizard/domain/repositories/booking_wizard_repository.dart';

class GetSeatMapUseCase {
  const GetSeatMapUseCase(this._repo);

  final BookingWizardRepository _repo;

  Future<Result<SeatMapData>> call({
    required String tripId,
    required String fromStopId,
    required String toStopId,
  }) =>
      _repo.getSeatMap(
        tripId: tripId,
        fromStopId: fromStopId,
        toStopId: toStopId,
      );
}

class LockSeatsUseCase {
  const LockSeatsUseCase(this._repo);

  final BookingWizardRepository _repo;

  Future<Result<SeatLock>> call({
    required String tripId,
    required String fromStopId,
    required String toStopId,
    required List<String> seatIds,
    required Map<String, String> seatGenders,
    required int lockDurationMinutes,
    required List<SeatItem> selectedSeatDetails,
    String routeLabel = '',
  }) =>
      _repo.lockSeats(
        tripId: tripId,
        fromStopId: fromStopId,
        toStopId: toStopId,
        seatIds: seatIds,
        seatGenders: seatGenders,
        lockDurationMinutes: lockDurationMinutes,
        selectedSeatDetails: selectedSeatDetails,
        routeLabel: routeLabel,
      );
}

class UnlockSeatsUseCase {
  const UnlockSeatsUseCase(this._repo);

  final BookingWizardRepository _repo;

  Future<Result<void>> call(String lockToken) =>
      _repo.unlockSeats(lockToken: lockToken);
}

class GetSavedPassengersBriefUseCase {
  const GetSavedPassengersBriefUseCase(this._repo);

  final BookingWizardRepository _repo;

  Future<Result<List<SavedPassengerBrief>>> call() =>
      _repo.getSavedPassengers();
}

class ValidateCouponUseCase {
  const ValidateCouponUseCase(this._repo);

  final BookingWizardRepository _repo;

  Future<Result<CouponQuote>> call({
    required String code,
    required double grossAmount,
    required String passengerPhone,
  }) =>
      _repo.validateCoupon(
        code: code.trim().toUpperCase(),
        grossAmount: grossAmount,
        passengerPhone: passengerPhone.trim(),
      );
}

class CreateBookingUseCase {
  const CreateBookingUseCase(this._repo);

  final BookingWizardRepository _repo;

  Future<Result<BookingCreated>> call({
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
  }) =>
      _repo.createBooking(
        tripId: tripId,
        lockToken: lockToken,
        fromStopId: fromStopId,
        toStopId: toStopId,
        passengerName: passengerName.trim(),
        passengerPhone: passengerPhone.trim(),
        passengerEmail:
            passengerEmail?.trim().isEmpty == true ? null : passengerEmail?.trim(),
        couponCode:
            couponCode?.trim().isEmpty == true ? null : couponCode?.trim().toUpperCase(),
        passengers: passengers,
        routeLabel: routeLabel,
      );
}
