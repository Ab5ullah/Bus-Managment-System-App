import 'package:equatable/equatable.dart';

class LockedSeat extends Equatable {
  const LockedSeat({
    required this.seatId,
    required this.seatNumber,
    required this.deck,
    required this.row,
    required this.column,
    required this.seatType,
    required this.isLadiesOnly,
    required this.fare,
    this.assignedGender = 'MALE',
    this.femaleAdjacentRestricted = false,
  });

  final String seatId;
  final String seatNumber;
  final int deck;
  final int row;
  final int column;
  final String seatType;
  final bool isLadiesOnly;
  final double fare;
  final String assignedGender;
  final bool femaleAdjacentRestricted;

  bool get isFemaleLocked =>
      isLadiesOnly ||
      femaleAdjacentRestricted ||
      assignedGender.toUpperCase() == 'FEMALE' && isLadiesOnly;

  @override
  List<Object?> get props => [
        seatId,
        seatNumber,
        deck,
        row,
        column,
        seatType,
        isLadiesOnly,
        fare,
        assignedGender,
        femaleAdjacentRestricted,
      ];
}

class SeatLock extends Equatable {
  const SeatLock({
    required this.lockToken,
    required this.lockedUntilUtc,
    required this.expiresInSeconds,
    required this.tripId,
    required this.fromStopId,
    required this.toStopId,
    required this.lockedSeats,
    this.routeLabel = '',
  });

  final String lockToken;
  final DateTime lockedUntilUtc;
  final int expiresInSeconds;
  final String tripId;
  final String fromStopId;
  final String toStopId;
  final List<LockedSeat> lockedSeats;
  final String routeLabel;

  double get grossFare =>
      lockedSeats.fold(0, (sum, seat) => sum + seat.fare);

  @override
  List<Object?> get props => [
        lockToken,
        lockedUntilUtc,
        expiresInSeconds,
        tripId,
        fromStopId,
        toStopId,
        lockedSeats,
        routeLabel,
      ];
}
