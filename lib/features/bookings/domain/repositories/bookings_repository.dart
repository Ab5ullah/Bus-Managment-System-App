import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';

abstract interface class BookingsRepository {
  Future<Result<PaginatedBookings>> getMyBookings({
    int page = 1,
    int pageSize = AppConstants.defaultPageSize,
  });

  Future<Result<BookingDetail>> getBookingDetail(String pnr);

  Future<List<BookingSummary>> getCachedBookings();

  Future<BookingDetail?> getCachedBookingDetail(String pnr);
}
