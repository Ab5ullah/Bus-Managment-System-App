import 'dart:convert';

import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/booking_wizard/data/models/seat_lock_model.dart';
import 'package:bus_app/features/search/data/models/trip_summary_model.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';

class WizardSnapshot {
  const WizardSnapshot({
    this.trip,
    this.selectedSeatIds = const [],
    this.seatGenders = const {},
    this.activeGender = 'MALE',
    this.seatLock,
  });

  final TripSummary? trip;
  final List<String> selectedSeatIds;
  final Map<String, String> seatGenders;
  final String activeGender;
  final SeatLockModel? seatLock;
}

abstract interface class BookingWizardLocalDataSource {
  WizardSnapshot? loadSnapshot();
  Future<void> saveSnapshot({
    TripSummary? trip,
    required List<String> selectedSeatIds,
    required Map<String, String> seatGenders,
    required String activeGender,
    SeatLockModel? seatLock,
  });
  Future<void> clearSnapshot();
}

class BookingWizardLocalDataSourceImpl
    implements BookingWizardLocalDataSource {
  const BookingWizardLocalDataSourceImpl(this._prefs);

  final PreferencesService _prefs;

  @override
  WizardSnapshot? loadSnapshot() {
    final raw = _prefs.getWizardStateJson();
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return null;

      final tripMap = map['trip'];
      final trip = tripMap is Map<String, dynamic>
          ? TripSummaryModel.fromJson(tripMap)
          : null;

      final seatIdsRaw = map['selected_seat_ids'];
      final selectedIds = seatIdsRaw is List
          ? seatIdsRaw.map((e) => e.toString()).toList(growable: false)
          : const <String>[];

      final gendersRaw = map['seat_genders'];
      final seatGenders = gendersRaw is Map
          ? gendersRaw.map(
              (k, v) => MapEntry(k.toString(), v.toString().toUpperCase()),
            )
          : const <String, String>{};

      final lockRaw = map['seat_lock'];
      SeatLockModel? seatLock;
      if (lockRaw is Map<String, dynamic>) {
        seatLock = SeatLockModel.fromJson(
          lockRaw,
          tripId: (lockRaw['trip_id'] ?? trip?.tripId ?? '').toString(),
          fromStopId: (lockRaw['from_stop'] ?? trip?.fromStopId ?? '').toString(),
          toStopId: (lockRaw['to_stop'] ?? trip?.toStopId ?? '').toString(),
        );
      }

      return WizardSnapshot(
        trip: trip,
        selectedSeatIds: selectedIds,
        seatGenders: seatGenders,
        activeGender: (map['active_gender'] ?? 'MALE').toString().toUpperCase(),
        seatLock: seatLock,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveSnapshot({
    TripSummary? trip,
    required List<String> selectedSeatIds,
    required Map<String, String> seatGenders,
    required String activeGender,
    SeatLockModel? seatLock,
  }) {
    final tripJson = trip == null
        ? null
        : TripSummaryModel(
            tripId: trip.tripId,
            fromStopId: trip.fromStopId,
            toStopId: trip.toStopId,
            originCity: trip.originCity,
            destinationCity: trip.destinationCity,
            originTerminalName: trip.originTerminalName,
            destinationTerminalName: trip.destinationTerminalName,
            departureTimeUtc: trip.departureTimeUtc,
            arrivalTimeUtc: trip.arrivalTimeUtc,
            durationText: trip.durationText,
            busType: trip.busType,
            busRegistration: trip.busRegistration,
            availableSeats: trip.availableSeats,
            fare: trip.fare,
            currency: trip.currency,
            isPeakPricing: trip.isPeakPricing,
            isSoldOutFlag: trip.isSoldOutFlag,
          ).toJson();

    return _prefs.saveWizardStateJson(
      jsonEncode({
        'trip': ?tripJson,
        'selected_seat_ids': selectedSeatIds,
        'seat_genders': seatGenders,
        'active_gender': activeGender,
        if (seatLock != null) 'seat_lock': seatLock.toJson(),
      }),
    );
  }

  @override
  Future<void> clearSnapshot() => _prefs.clearWizardState();
}
