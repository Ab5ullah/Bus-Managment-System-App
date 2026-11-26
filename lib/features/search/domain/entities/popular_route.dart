import 'package:equatable/equatable.dart';

class PopularRoute extends Equatable {
  const PopularRoute({
    required this.origin,
    required this.destination,
    this.routeId = '',
    this.code = '',
    this.name = '',
    this.distanceKm,
    this.durationMinutes,
    this.upcomingTrips,
    this.originDisplay,
    this.destinationDisplay,
  });

  final String routeId;
  final String code;
  final String name;
  final String origin;
  final String destination;
  final double? distanceKm;
  final int? durationMinutes;
  final int? upcomingTrips;
  final String? originDisplay;
  final String? destinationDisplay;

  String get originLabel => originDisplay ?? origin;
  String get destinationLabel => destinationDisplay ?? destination;

  String get formattedDuration {
    final mins = durationMinutes ?? 0;
    if (mins <= 0) return '';
    final h = mins ~/ 60;
    final m = mins % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  String get metaSummary {
    final parts = <String>[];
    if (distanceKm != null && distanceKm! > 0) {
      parts.add('${distanceKm!.toStringAsFixed(0)} km');
    }
    final dur = formattedDuration;
    if (dur.isNotEmpty) {
      parts.add(dur);
    }
    return parts.join(' · ');
  }

  @override
  List<Object?> get props => [
    routeId,
    code,
    name,
    origin,
    destination,
    distanceKm,
    durationMinutes,
    upcomingTrips,
    originDisplay,
    destinationDisplay,
  ];
}
