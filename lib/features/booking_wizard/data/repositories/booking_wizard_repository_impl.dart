import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/booking_wizard/data/datasources/booking_wizard_remote_datasource.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_lock.dart';
import 'package:bus_app/features/booking_wizard/domain/repositories/booking_wizard_repository.dart';

class BookingWizardRepositoryImpl implements BookingWizardRepository {
  const BookingWizardRepositoryImpl(this._remote);

  final BookingWizardRemoteDataSource _remote;

  @override
  Future<Result<SeatMapData>> getSeatMap({
    required String tripId,
    required String fromStopId,
    required String toStopId,
  }) async {
    try {
      final data = await _remote.getSeatMap(
        tripId: tripId,
        fromStopId: fromStopId,
        toStopId: toStopId,
      );
      return Result.success(data);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<SeatLock>> lockSeats({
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
      final lock = await _remote.lockSeats(
        tripId: tripId,
        fromStopId: fromStopId,
        toStopId: toStopId,
        seatIds: seatIds,
        seatGenders: seatGenders,
        lockDurationMinutes: lockDurationMinutes,
        selectedSeatDetails: selectedSeatDetails,
        routeLabel: routeLabel,
      );
      return Result.success(lock);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<void>> unlockSeats({required String lockToken}) async {
    try {
      await _remote.unlockSeats(lockToken: lockToken);
      return const Result.success(null);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<List<SavedPassengerBrief>>> getSavedPassengers() async {
    try {
      final list = await _remote.getSavedPassengers();
      return Result.success(list);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<CouponQuote>> validateCoupon({
    required String code,
    required double grossAmount,
    required String passengerPhone,
  }) async {
    try {
      final quote = await _remote.validateCoupon(
        code: code,
        grossAmount: grossAmount,
        passengerPhone: passengerPhone,
      );
      return Result.success(quote);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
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
  }) async {
    try {
      final created = await _remote.createBooking(
        tripId: tripId,
        lockToken: lockToken,
        fromStopId: fromStopId,
        toStopId: toStopId,
        passengerName: passengerName,
        passengerPhone: passengerPhone,
        passengerEmail: passengerEmail,
        couponCode: couponCode,
        passengers: passengers,
        routeLabel: routeLabel,
      );
      return Result.success(created);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }
}
