import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/bookings/data/models/booking_models.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';

abstract interface class BookingsLocalDataSource {
  Future<void> cacheBookings(List<BookingSummary> bookings);

  Future<List<BookingSummary>> getCachedBookings();

  Future<void> cacheBookingDetail(BookingDetail detail);

  Future<BookingDetail?> getCachedBookingDetail(String pnr);
}

class BookingsLocalDataSourceImpl implements BookingsLocalDataSource {
  BookingsLocalDataSourceImpl(this._prefs);

  static const String _detailPrefix = 'safarline_cached_booking_detail_';

  final PreferencesService _prefs;

  @override
  Future<void> cacheBookings(List<BookingSummary> bookings) async {
    final jsonList = bookings
        .map(
          (b) => (b is BookingSummaryModel
                  ? b
                  : BookingSummaryModel(
                      id: b.id,
                      pnr: b.pnr,
                      status: b.status,
                      netAmount: b.netAmount,
                      currency: b.currency,
                      routeName: b.routeName,
                      originTerminal: b.originTerminal,
                      originCity: b.originCity,
                      destinationTerminal: b.destinationTerminal,
                      destinationCity: b.destinationCity,
                      departureTimeUtc: b.departureTimeUtc,
                      arrivalTimeUtc: b.arrivalTimeUtc,
                      seatNumbers: b.seatNumbers,
                      expiresAtUtc: b.expiresAtUtc,
                      createdAtUtc: b.createdAtUtc,
                    ))
              .toJson(),
        )
        .toList(growable: false);
    await _prefs.setJsonCache(AppConstants.prefKeyCachedBookings, jsonList);
  }

  @override
  Future<List<BookingSummary>> getCachedBookings() async {
    final raw = _prefs.getJsonCache(AppConstants.prefKeyCachedBookings);
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(BookingSummaryModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> cacheBookingDetail(BookingDetail detail) async {
    if (detail.pnr.trim().isEmpty) return;
    final model = detail is BookingDetailModel
        ? detail
        : BookingDetailModel(
            id: detail.id,
            pnr: detail.pnr,
            status: detail.status,
            totalGrossFare: detail.totalGrossFare,
            discountAmount: detail.discountAmount,
            taxAmount: detail.taxAmount,
            serviceFee: detail.serviceFee,
            netAmount: detail.netAmount,
            currency: detail.currency,
            routeName: detail.routeName,
            routeCode: detail.routeCode,
            originTerminal: detail.originTerminal,
            originCity: detail.originCity,
            destinationTerminal: detail.destinationTerminal,
            destinationCity: detail.destinationCity,
            departureTimeUtc: detail.departureTimeUtc,
            arrivalTimeUtc: detail.arrivalTimeUtc,
            busType: detail.busType,
            busRegistration: detail.busRegistration,
            seats: detail.seats,
            paymentMethod: detail.paymentMethod,
            paymentStatus: detail.paymentStatus,
            receiptNumber: detail.receiptNumber,
            paidAtUtc: detail.paidAtUtc,
            expiresAtUtc: detail.expiresAtUtc,
            createdAtUtc: detail.createdAtUtc,
            totalRefunded: detail.totalRefunded,
          );
    await _prefs.setJsonCache(
      '$_detailPrefix${detail.pnr.trim().toUpperCase()}',
      model.toJson(),
    );
  }

  @override
  Future<BookingDetail?> getCachedBookingDetail(String pnr) async {
    if (pnr.trim().isEmpty) return null;
    final raw =
        _prefs.getJsonCache('$_detailPrefix${pnr.trim().toUpperCase()}');
    if (raw is! Map<String, dynamic>) return null;
    return BookingDetailModel.fromJson(raw);
  }
}
