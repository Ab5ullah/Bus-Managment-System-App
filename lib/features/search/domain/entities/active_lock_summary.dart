import 'package:equatable/equatable.dart';

class ActiveLockSummary extends Equatable {
  const ActiveLockSummary({
    required this.lockToken,
    required this.lockedUntilUtc,
    required this.tripId,
    required this.fromStopId,
    required this.toStopId,
    required this.seatNumbers,
    this.routeLabel = '',
  });

  final String lockToken;
  final DateTime lockedUntilUtc;
  final String tripId;
  final String fromStopId;
  final String toStopId;
  final List<String> seatNumbers;
  final String routeLabel;

  String get seatsDisplay => seatNumbers.join(', ');

  @override
  List<Object?> get props => [
        lockToken,
        lockedUntilUtc,
        tripId,
        fromStopId,
        toStopId,
        seatNumbers,
        routeLabel,
      ];
}
