import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/bookings/data/datasources/bookings_local_datasource.dart';
import 'package:bus_app/features/bookings/data/datasources/bookings_remote_datasource.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';
import 'package:bus_app/features/bookings/domain/repositories/bookings_repository.dart';

class BookingsRepositoryImpl implements BookingsRepository {
  BookingsRepositoryImpl(this._remote, this._local);

  final BookingsRemoteDataSource _remote;
  final BookingsLocalDataSource _local;

  @override
  Future<Result<PaginatedBookings>> getMyBookings({
    int page = 1,
    int pageSize = AppConstants.defaultPageSize,
  }) async {
    try {
      final result = await _remote.getMyBookings(page: page, pageSize: pageSize);
      if (page == 1) {
        await _local.cacheBookings(result.bookings);
      }
      return Result.success(result);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<BookingDetail>> getBookingDetail(String pnr) async {
    try {
      final detail = await _remote.getBookingDetail(pnr);
      await _local.cacheBookingDetail(detail);
      return Result.success(detail);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<List<BookingSummary>> getCachedBookings() {
    return _local.getCachedBookings();
  }

  @override
  Future<BookingDetail?> getCachedBookingDetail(String pnr) {
    return _local.getCachedBookingDetail(pnr);
  }
}
