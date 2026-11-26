import 'package:equatable/equatable.dart';

class RouteSummary extends Equatable {
  const RouteSummary({
    required this.id,
    required this.code,
    required this.name,
    required this.distanceKm,
    required this.stopsCount,
    this.originCity = '',
    this.destinationCity = '',
  });

  final String id;
  final String code;
  final String name;
  final double distanceKm;
  final int stopsCount;
  final String originCity;
  final String destinationCity;

  @override
  List<Object?> get props => [
        id,
        code,
        name,
        distanceKm,
        stopsCount,
        originCity,
        destinationCity,
      ];
}
