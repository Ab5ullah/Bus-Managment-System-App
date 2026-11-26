import 'package:bus_app/features/routes/domain/entities/route_detail.dart';
import 'package:bus_app/features/routes/domain/entities/route_summary.dart';

class RouteSummaryModel extends RouteSummary {
  const RouteSummaryModel({
    required super.id,
    required super.code,
    required super.name,
    required super.distanceKm,
    required super.stopsCount,
    super.originCity,
    super.destinationCity,
  });

  factory RouteSummaryModel.fromJson(Map<String, dynamic> json) {
    final stopsList = json['stops'];
    final count = _parseInt(
      json['stops_count'] ?? json['total_stops'],
      stopsList is List ? stopsList.length : 0,
    );
    return RouteSummaryModel(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? json['route_code'] ?? '').toString(),
      name: (json['name'] ?? json['route_name'] ?? '').toString(),
      distanceKm: _parseDouble(json['distance_km'] ?? json['total_distance_km']),
      stopsCount: count,
      originCity: (json['origin_city'] ?? '').toString(),
      destinationCity: (json['destination_city'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'distance_km': distanceKm,
        'stops_count': stopsCount,
        'origin_city': originCity,
        'destination_city': destinationCity,
      };

  static int _parseInt(dynamic val, int fallback) {
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val?.toString() ?? '') ?? fallback;
  }

  static double _parseDouble(dynamic val) {
    if (val is num) return val.toDouble();
    return double.tryParse(val?.toString() ?? '') ?? 0;
  }
}

class RouteStopModel extends RouteStop {
  const RouteStopModel({
    required super.id,
    required super.sequence,
    required super.terminalName,
    required super.terminalCode,
    required super.city,
    super.distanceFromOriginKm,
    super.estimatedMinutesFromOrigin,
  });

  factory RouteStopModel.fromJson(Map<String, dynamic> json, int index) {
    final terminal = json['terminal'] is Map<String, dynamic>
        ? json['terminal'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return RouteStopModel(
      id: (json['id'] ?? terminal['id'] ?? '').toString(),
      sequence: RouteSummaryModel._parseInt(
        json['sequence'] ?? json['stop_order'] ?? json['order'],
        index + 1,
      ),
      terminalName: (json['terminal_name'] ?? terminal['name'] ?? '').toString(),
      terminalCode: (json['terminal_code'] ?? terminal['code'] ?? '').toString(),
      city: (json['city'] ?? json['city_name'] ?? terminal['city'] ?? '')
          .toString(),
      distanceFromOriginKm: RouteSummaryModel._parseDouble(
        json['distance_from_origin_km'] ?? json['distance_km'],
      ),
      estimatedMinutesFromOrigin: RouteSummaryModel._parseInt(
        json['estimated_minutes_from_origin'] ?? json['offset_minutes'],
        0,
      ),
    );
  }
}

class RouteDetailModel extends RouteDetail {
  const RouteDetailModel({
    required super.id,
    required super.code,
    required super.name,
    required super.distanceKm,
    required super.stops,
  });

  factory RouteDetailModel.fromJson(Map<String, dynamic> json) {
    final stopsRaw = json['stops'] ?? json['route_stops'] ?? const <dynamic>[];
    final stops = stopsRaw is List
        ? List<RouteStop>.generate(
            stopsRaw.length,
            (i) => RouteStopModel.fromJson(
              stopsRaw[i] is Map<String, dynamic>
                  ? stopsRaw[i] as Map<String, dynamic>
                  : const <String, dynamic>{},
              i,
            ),
          )
        : const <RouteStop>[];

    stops.sort((a, b) => a.sequence.compareTo(b.sequence));

    return RouteDetailModel(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? json['route_code'] ?? '').toString(),
      name: (json['name'] ?? json['route_name'] ?? '').toString(),
      distanceKm: RouteSummaryModel._parseDouble(
        json['distance_km'] ?? json['total_distance_km'],
      ),
      stops: stops,
    );
  }
}
