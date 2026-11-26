import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';

class SeatItemModel extends SeatItem {
  const SeatItemModel({
    required super.id,
    required super.seatNumber,
    required super.row,
    required super.column,
    required super.deck,
    required super.seatType,
    required super.isLadiesOnly,
    required super.status,
    required super.fare,
    required super.isAvailable,
    super.occupiedGender,
    super.femaleAdjacentRestricted,
    super.allowedGenders,
  });

  factory SeatItemModel.fromJson(Map<String, dynamic> json) {
    final status = (json['status'] ?? 'AVAILABLE').toString().toUpperCase();
    final isAvailable = json['is_available'] is bool
        ? json['is_available'] as bool
        : status == 'AVAILABLE';

    final allowedRaw = json['allowed_genders'];
    final allowed = allowedRaw is List
        ? allowedRaw.map((e) => e.toString().toUpperCase()).toList(growable: false)
        : const ['MALE', 'FEMALE', 'OTHER'];

    return SeatItemModel(
      id: (json['id'] ?? json['seat_id'] ?? '').toString(),
      seatNumber: (json['seat_number'] ?? json['number'] ?? '').toString(),
      row: _parseInt(json['row'], 1),
      column: _parseInt(json['column'] ?? json['col'], 1),
      deck: _parseInt(json['deck'] ?? json['deck_number'], 1),
      seatType: (json['seat_type'] ?? 'STANDARD').toString(),
      isLadiesOnly: json['is_ladies_only'] == true || json['ladies_only'] == true,
      status: status,
      fare: CurrencyFormatter.parseAmount(json['fare'] ?? json['price']) ?? 0,
      isAvailable: isAvailable,
      occupiedGender: json['occupied_gender']?.toString().toUpperCase(),
      femaleAdjacentRestricted: json['female_adjacent_restricted'] == true,
      allowedGenders: allowed,
    );
  }

  static int _parseInt(dynamic val, int fallback) {
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val?.toString() ?? '') ?? fallback;
  }
}

class SeatMapModel extends SeatMapData {
  const SeatMapModel({
    required super.tripId,
    required super.fromStopId,
    required super.toStopId,
    required super.seats,
    required super.decks,
    super.currency,
  });

  factory SeatMapModel.fromJson(
    dynamic raw, {
    required String tripId,
    required String fromStopId,
    required String toStopId,
  }) {
    List<dynamic> seatsRaw = const [];
    String currency = 'PKR';

    if (raw is List) {
      seatsRaw = raw;
    } else if (raw is Map<String, dynamic>) {
      currency = (raw['currency'] ?? 'PKR').toString();
      final candidate = raw['seats'] ?? raw['seat_map'] ?? raw['items'];
      if (candidate is List) {
        seatsRaw = candidate;
      } else if (raw['decks'] is List) {
        // Also support deck-grouped API response [{deck: 1, seats: [...]}]
        final aggregated = <dynamic>[];
        for (final deckEntry in raw['decks'] as List) {
          if (deckEntry is Map<String, dynamic> && deckEntry['seats'] is List) {
            aggregated.addAll(deckEntry['seats'] as List);
          }
        }
        seatsRaw = aggregated;
      }
    }

    final seats = seatsRaw
        .whereType<Map<String, dynamic>>()
        .map(SeatItemModel.fromJson)
        .toList(growable: false);

    final decksSet = seats.map((s) => s.deck).toSet().toList()..sort();
    return SeatMapModel(
      tripId: tripId,
      fromStopId: fromStopId,
      toStopId: toStopId,
      seats: seats,
      decks: decksSet.isEmpty ? const [1] : decksSet,
      currency: currency,
    );
  }
}
