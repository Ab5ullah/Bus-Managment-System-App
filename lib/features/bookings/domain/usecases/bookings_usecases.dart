import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';
import 'package:bus_app/features/bookings/domain/repositories/bookings_repository.dart';

class GetMyBookingsUseCase {
  const GetMyBookingsUseCase(this._repository);
  final BookingsRepository _repository;

  Future<Result<PaginatedBookings>> call({
    int page = 1,
    int pageSize = AppConstants.defaultPageSize,
  }) {
    return _repository.getMyBookings(page: page, pageSize: pageSize);
  }
}

class GetBookingDetailUseCase {
  const GetBookingDetailUseCase(this._repository);
  final BookingsRepository _repository;

  Future<Result<BookingDetail>> call(String pnr) {
    return _repository.getBookingDetail(pnr);
  }
}

class GetCachedBookingsUseCase {
  const GetCachedBookingsUseCase(this._repository);
  final BookingsRepository _repository;

  Future<List<BookingSummary>> call() {
    return _repository.getCachedBookings();
  }
}

class GetCachedBookingDetailUseCase {
  const GetCachedBookingDetailUseCase(this._repository);
  final BookingsRepository _repository;

  Future<BookingDetail?> call(String pnr) {
    return _repository.getCachedBookingDetail(pnr);
  }
}
