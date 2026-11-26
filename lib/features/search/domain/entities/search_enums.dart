import 'package:equatable/equatable.dart';

enum BusClass {
  standardAc('STANDARD_AC'),
  executive('EXECUTIVE'),
  luxury('LUXURY'),
  sleeper('SLEEPER');

  const BusClass(this.apiValue);
  final String apiValue;
}

enum DepartureWindow {
  morning('morning'),
  afternoon('afternoon'),
  night('night');

  const DepartureWindow(this.apiValue);
  final String apiValue;
}

enum TripSortBy {
  departureAsc('departure_asc'),
  departureDesc('departure_desc'),
  priceAsc('price_asc'),
  priceDesc('price_desc'),
  durationAsc('duration_asc');

  const TripSortBy(this.apiValue);
  final String apiValue;
}

class LocationOption extends Equatable {
  const LocationOption({
    required this.displayName,
    required this.queryValue,
    this.city,
    this.terminalCode,
  });

  final String displayName;
  final String queryValue;
  final String? city;
  final String? terminalCode;

  @override
  List<Object?> get props => [displayName, queryValue, city, terminalCode];
}
