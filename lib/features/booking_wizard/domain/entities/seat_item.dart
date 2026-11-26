import 'package:equatable/equatable.dart';

class SeatItem extends Equatable {
  const SeatItem({
    required this.id,
    required this.seatNumber,
    required this.row,
    required this.column,
    required this.deck,
    required this.seatType,
    required this.isLadiesOnly,
    required this.status,
    required this.fare,
    required this.isAvailable,
    this.occupiedGender,
    this.femaleAdjacentRestricted = false,
    this.allowedGenders = const ['MALE', 'FEMALE', 'OTHER'],
  });

  final String id;
  final String seatNumber;
  final int row;
  final int column;
  final int deck;
  final String seatType;
  final bool isLadiesOnly;
  final String status;
  final double fare;
  final bool isAvailable;
  final String? occupiedGender;
  final bool femaleAdjacentRestricted;
  final List<String> allowedGenders;

  String get normalizedStatus => status.trim().toUpperCase();

  bool get isBlocked => normalizedStatus == 'BLOCKED';

  bool get isOccupied =>
      normalizedStatus == 'BOOKED' || normalizedStatus == 'LOCKED';

  bool get isOpen => isAvailable && normalizedStatus == 'AVAILABLE';

  bool get isFemaleRestricted {
    if (isLadiesOnly || femaleAdjacentRestricted) return true;
    if (allowedGenders.isNotEmpty) {
      final upper = allowedGenders.map((e) => e.toUpperCase()).toSet();
      return upper.contains('FEMALE') && !upper.contains('MALE');
    }
    return false;
  }

  bool isSelectableFor(String activeGender) {
    if (!isOpen) return false;
    if (isFemaleRestricted && activeGender.toUpperCase() != 'FEMALE') {
      return false;
    }
    return true;
  }

  @override
  List<Object?> get props => [
        id,
        seatNumber,
        row,
        column,
        deck,
        seatType,
        isLadiesOnly,
        status,
        fare,
        isAvailable,
        occupiedGender,
        femaleAdjacentRestricted,
        allowedGenders,
      ];
}

class SeatMapData extends Equatable {
  const SeatMapData({
    required this.tripId,
    required this.fromStopId,
    required this.toStopId,
    required this.seats,
    required this.decks,
    this.currency = 'PKR',
  });

  final String tripId;
  final String fromStopId;
  final String toStopId;
  final List<SeatItem> seats;
  final List<int> decks;
  final String currency;

  @override
  List<Object?> get props => [
        tripId,
        fromStopId,
        toStopId,
        seats,
        decks,
        currency,
      ];
}
