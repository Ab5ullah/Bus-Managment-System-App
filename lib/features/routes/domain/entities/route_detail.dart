import 'package:equatable/equatable.dart';

class RouteStop extends Equatable {
  const RouteStop({
    required this.id,
    required this.sequence,
    required this.terminalName,
    required this.terminalCode,
    required this.city,
    this.distanceFromOriginKm = 0,
    this.estimatedMinutesFromOrigin = 0,
  });

  final String id;
  final int sequence;
  final String terminalName;
  final String terminalCode;
  final String city;
  final double distanceFromOriginKm;
  final int estimatedMinutesFromOrigin;

  @override
  List<Object?> get props => [
        id,
        sequence,
        terminalName,
        terminalCode,
        city,
        distanceFromOriginKm,
        estimatedMinutesFromOrigin,
      ];
}

class RouteDetail extends Equatable {
  const RouteDetail({
    required this.id,
    required this.code,
    required this.name,
    required this.distanceKm,
    required this.stops,
  });

  final String id;
  final String code;
  final String name;
  final double distanceKm;
  final List<RouteStop> stops;

  String get originQuery =>
      stops.isNotEmpty ? (stops.first.city.isNotEmpty ? stops.first.city : stops.first.terminalCode) : '';

  String get destinationQuery =>
      stops.length >= 2 ? (stops.last.city.isNotEmpty ? stops.last.city : stops.last.terminalCode) : '';

  @override
  List<Object?> get props => [id, code, name, distanceKm, stops];
}
