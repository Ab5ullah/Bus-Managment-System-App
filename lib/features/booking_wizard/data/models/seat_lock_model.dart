import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_lock.dart';

class LockedSeatModel extends LockedSeat {
  const LockedSeatModel({
    required super.seatId,
    required super.seatNumber,
    required super.deck,
    required super.row,
    required super.column,
    required super.seatType,
    required super.isLadiesOnly,
    required super.fare,
    super.assignedGender,
    super.femaleAdjacentRestricted,
  });

  factory LockedSeatModel.fromJson(
    Map<String, dynamic> json, {
    Map<String, String> genderMap = const {},
    Map<String, SeatItem> fallbackSeats = const {},
  }) {
    final seatId = (json['seat_id'] ?? json['id'] ?? '').toString();
    final fallback = fallbackSeats[seatId];

    return LockedSeatModel(
      seatId: seatId,
      seatNumber: (json['seat_number'] ?? fallback?.seatNumber ?? '').toString(),
      deck: _parseInt(json['deck'], fallback?.deck ?? 1),
      row: _parseInt(json['row'], fallback?.row ?? 1),
      column: _parseInt(json['column'], fallback?.column ?? 1),
      seatType: (json['seat_type'] ?? fallback?.seatType ?? 'STANDARD').toString(),
      isLadiesOnly: json['is_ladies_only'] == true ||
          (fallback?.isLadiesOnly ?? false),
      fare: CurrencyFormatter.parseAmount(json['fare'] ?? json['price']) ??
          fallback?.fare ??
          0,
      assignedGender: (genderMap[seatId] ??
              json['gender'] ??
              json['assigned_gender'] ??
              'MALE')
          .toString()
          .toUpperCase(),
      femaleAdjacentRestricted: json['female_adjacent_restricted'] == true ||
          (fallback?.femaleAdjacentRestricted ?? false),
    );
  }

  Map<String, dynamic> toJson() => {
        'seat_id': seatId,
        'seat_number': seatNumber,
        'deck': deck,
        'row': row,
        'column': column,
        'seat_type': seatType,
        'is_ladies_only': isLadiesOnly,
        'fare': fare,
        'gender': assignedGender,
        'female_adjacent_restricted': femaleAdjacentRestricted,
      };

  static int _parseInt(dynamic val, int fallback) {
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val?.toString() ?? '') ?? fallback;
  }
}

class SeatLockModel extends SeatLock {
  const SeatLockModel({
    required super.lockToken,
    required super.lockedUntilUtc,
    required super.expiresInSeconds,
    required super.tripId,
    required super.fromStopId,
    required super.toStopId,
    required super.lockedSeats,
    super.routeLabel,
  });

  /// Supports both `[BP]` (`locked_seats[]`) and `[PM]` (`seat_ids[]`) shapes (O-06).
  factory SeatLockModel.fromJson(
    Map<String, dynamic> json, {
    required String tripId,
    required String fromStopId,
    required String toStopId,
    Map<String, String> seatGenders = const {},
    List<SeatItem> selectedSeats = const [],
    String routeLabel = '',
  }) {
    final fallbackById = {for (final s in selectedSeats) s.id: s};

    final lockedUntil =
        DateTimeUtils.parseUtc(json['locked_until']?.toString()) ??
            DateTime.now().toUtc().add(const Duration(minutes: 10));

    final expRaw = json['expires_in_seconds'];
    final expiresIn = expRaw is num
        ? expRaw.toInt()
        : int.tryParse(expRaw?.toString() ?? '') ?? 600;

    final seats = <LockedSeatModel>[];
    final rawLockedSeats = json['locked_seats'];
    if (rawLockedSeats is List) {
      for (final item in rawLockedSeats) {
        if (item is Map<String, dynamic>) {
          seats.add(
            LockedSeatModel.fromJson(
              item,
              genderMap: seatGenders,
              fallbackSeats: fallbackById,
            ),
          );
        }
      }
    } else if (json['seat_ids'] is List) {
      for (final idRaw in json['seat_ids'] as List) {
        final id = idRaw.toString();
        final s = fallbackById[id];
        seats.add(
          LockedSeatModel(
            seatId: id,
            seatNumber: s?.seatNumber ?? id,
            deck: s?.deck ?? 1,
            row: s?.row ?? 1,
            column: s?.column ?? 1,
            seatType: s?.seatType ?? 'STANDARD',
            isLadiesOnly: s?.isLadiesOnly ?? false,
            fare: s?.fare ?? 0,
            assignedGender: (seatGenders[id] ?? 'MALE').toUpperCase(),
            femaleAdjacentRestricted: s?.femaleAdjacentRestricted ?? false,
          ),
        );
      }
    } else {
      for (final s in selectedSeats) {
        seats.add(
          LockedSeatModel(
            seatId: s.id,
            seatNumber: s.seatNumber,
            deck: s.deck,
            row: s.row,
            column: s.column,
            seatType: s.seatType,
            isLadiesOnly: s.isLadiesOnly,
            fare: s.fare,
            assignedGender: (seatGenders[s.id] ?? 'MALE').toUpperCase(),
            femaleAdjacentRestricted: s.femaleAdjacentRestricted,
          ),
        );
      }
    }

    return SeatLockModel(
      lockToken: (json['lock_token'] ?? '').toString(),
      lockedUntilUtc: lockedUntil,
      expiresInSeconds: expiresIn,
      tripId: (json['trip_id'] ?? tripId).toString(),
      fromStopId: (json['from_stop'] ?? json['from_stop_id'] ?? fromStopId)
          .toString(),
      toStopId:
          (json['to_stop'] ?? json['to_stop_id'] ?? toStopId).toString(),
      lockedSeats: seats,
      routeLabel: (json['route_name'] ?? routeLabel).toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'lock_token': lockToken,
        'locked_until': lockedUntilUtc.toIso8601String(),
        'expires_in_seconds': expiresInSeconds,
        'trip_id': tripId,
        'from_stop': fromStopId,
        'to_stop': toStopId,
        'route_name': routeLabel,
        'locked_seats': lockedSeats
            .map(
              (s) => s is LockedSeatModel
                  ? s.toJson()
                  : {
                      'seat_id': s.seatId,
                      'seat_number': s.seatNumber,
                      'deck': s.deck,
                      'row': s.row,
                      'column': s.column,
                      'seat_type': s.seatType,
                      'is_ladies_only': s.isLadiesOnly,
                      'fare': s.fare,
                      'gender': s.assignedGender,
                      'female_adjacent_restricted': s.femaleAdjacentRestricted,
                    },
            )
            .toList(growable: false),
      };
}
