import 'package:equatable/equatable.dart';
import 'package:bus_app/features/search/domain/entities/search_enums.dart';

class SearchTripsQuery extends Equatable {
  const SearchTripsQuery({
    required this.origin,
    required this.destination,
    this.originLabel,
    this.destinationLabel,
    this.date,
    this.busType,
    this.departureWindow,
    this.maxPrice,
    this.sortBy = TripSortBy.departureAsc,
    this.page = 1,
    this.pageSize = 10,
  });

  final String origin;
  final String destination;
  final String? originLabel;
  final String? destinationLabel;
  final DateTime? date;
  final BusClass? busType;
  final DepartureWindow? departureWindow;
  final double? maxPrice;
  final TripSortBy sortBy;
  final int page;
  final int pageSize;

  String get displayOrigin => originLabel ?? origin;
  String get displayDestination => destinationLabel ?? destination;

  bool get hasActiveFilters =>
      busType != null ||
      departureWindow != null ||
      maxPrice != null ||
      sortBy != TripSortBy.departureAsc;

  SearchTripsQuery copyWith({
    String? origin,
    String? destination,
    String? originLabel,
    String? destinationLabel,
    DateTime? date,
    bool clearDate = false,
    BusClass? busType,
    bool clearBusType = false,
    DepartureWindow? departureWindow,
    bool clearDepartureWindow = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    TripSortBy? sortBy,
    int? page,
    int? pageSize,
  }) {
    return SearchTripsQuery(
      origin: origin ?? this.origin,
      destination: destination ?? this.destination,
      originLabel: originLabel ?? this.originLabel,
      destinationLabel: destinationLabel ?? this.destinationLabel,
      date: clearDate ? null : (date ?? this.date),
      busType: clearBusType ? null : (busType ?? this.busType),
      departureWindow: clearDepartureWindow
          ? null
          : (departureWindow ?? this.departureWindow),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      sortBy: sortBy ?? this.sortBy,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
    );
  }

  SearchTripsQuery resetFilters() => SearchTripsQuery(
        origin: origin,
        destination: destination,
        originLabel: originLabel,
        destinationLabel: destinationLabel,
        date: date,
        page: 1,
        pageSize: pageSize,
      );

  @override
  List<Object?> get props => [
        origin,
        destination,
        originLabel,
        destinationLabel,
        date,
        busType,
        departureWindow,
        maxPrice,
        sortBy,
        page,
        pageSize,
      ];
}

class TripSummary extends Equatable {
  const TripSummary({
    required this.tripId,
    required this.fromStopId,
    required this.toStopId,
    required this.originCity,
    required this.destinationCity,
    required this.departureTimeUtc,
    required this.arrivalTimeUtc,
    required this.durationText,
    required this.busType,
    required this.busRegistration,
    required this.availableSeats,
    required this.fare,
    this.originTerminalName = '',
    this.destinationTerminalName = '',
    this.currency = 'PKR',
    this.isPeakPricing = false,
    this.isSoldOutFlag = false,
  });

  final String tripId;
  final String fromStopId;
  final String toStopId;
  final String originCity;
  final String destinationCity;
  final String originTerminalName;
  final String destinationTerminalName;
  final DateTime departureTimeUtc;
  final DateTime arrivalTimeUtc;
  final String durationText;
  final String busType;
  final String busRegistration;
  final int availableSeats;
  final double fare;
  final String currency;
  final bool isPeakPricing;
  final bool isSoldOutFlag;

  bool get isSoldOut => isSoldOutFlag || availableSeats <= 0;

  @override
  List<Object?> get props => [
        tripId,
        fromStopId,
        toStopId,
        originCity,
        destinationCity,
        originTerminalName,
        destinationTerminalName,
        departureTimeUtc,
        arrivalTimeUtc,
        durationText,
        busType,
        busRegistration,
        availableSeats,
        fare,
        currency,
        isPeakPricing,
        isSoldOutFlag,
      ];
}

class TripSearchPage extends Equatable {
  const TripSearchPage({
    required this.trips,
    required this.totalResults,
    required this.page,
    required this.hasMore,
  });

  final List<TripSummary> trips;
  final int totalResults;
  final int page;
  final bool hasMore;

  @override
  List<Object?> get props => [trips, totalResults, page, hasMore];
}
