import 'package:bus_app/features/search/domain/entities/popular_route.dart';

class PopularRouteModel extends PopularRoute {
  const PopularRouteModel({
    required super.origin,
    required super.destination,
    super.routeId,
    super.code,
    super.name,
    super.distanceKm,
    super.durationMinutes,
    super.upcomingTrips,
    super.originDisplay,
    super.destinationDisplay,
  });

  factory PopularRouteModel.fromJson(Map<String, dynamic> json) {
    final originRaw = json['origin'];
    final destRaw = json['destination'];

    final origin = originRaw is Map
        ? (originRaw['city'] ?? originRaw['name'] ?? '').toString()
        : (originRaw ?? json['origin_city'] ?? json['from_city'] ?? '')
            .toString();
    final destination = destRaw is Map
        ? (destRaw['city'] ?? destRaw['name'] ?? '').toString()
        : (destRaw ??
                json['destination_city'] ??
                json['to_city'] ??
                '')
            .toString();

    final tripsRaw = json['upcoming_trips'] ?? json['trips_count'];
    final int? upcomingTrips = tripsRaw == null
        ? null
        : (tripsRaw is num
            ? tripsRaw.toInt()
            : int.tryParse(tripsRaw.toString()));

    final distRaw = json['distance_km'];
    final double? distanceKm = distRaw == null
        ? null
        : (distRaw is num
            ? distRaw.toDouble()
            : double.tryParse(distRaw.toString()));

    final durRaw = json['duration_minutes'];
    final int? durationMinutes = durRaw == null
        ? null
        : (durRaw is num
            ? durRaw.toInt()
            : int.tryParse(durRaw.toString()));

    return PopularRouteModel(
      routeId: (json['route_id'] ?? json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      origin: origin,
      destination: destination,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      upcomingTrips: upcomingTrips,
      originDisplay: json['origin_name']?.toString(),
      destinationDisplay: json['destination_name']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (routeId.isNotEmpty) 'route_id': routeId,
        if (code.isNotEmpty) 'code': code,
        if (name.isNotEmpty) 'name': name,
        'origin_city': origin,
        'destination_city': destination,
        if (distanceKm != null) 'distance_km': distanceKm,
        if (durationMinutes != null) 'duration_minutes': durationMinutes,
        if (upcomingTrips != null) 'upcoming_trips': upcomingTrips,
        if (originDisplay != null) 'origin_name': originDisplay,
        if (destinationDisplay != null) 'destination_name': destinationDisplay,
      };
}
