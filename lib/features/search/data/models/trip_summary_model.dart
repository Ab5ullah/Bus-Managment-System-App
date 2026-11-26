import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';

class TripSummaryModel extends TripSummary {
  const TripSummaryModel({
    required super.tripId,
    required super.fromStopId,
    required super.toStopId,
    required super.originCity,
    required super.destinationCity,
    required super.departureTimeUtc,
    required super.arrivalTimeUtc,
    required super.durationText,
    required super.busType,
    required super.busRegistration,
    required super.availableSeats,
    required super.fare,
    super.originTerminalName,
    super.destinationTerminalName,
    super.currency,
    super.isPeakPricing,
    super.isSoldOutFlag,
  });

  factory TripSummaryModel.fromJson(Map<String, dynamic> json) {
    final segment = _asMap(json['segment_details']);
    final originMap = _asMap(json['origin']);
    final destMap = _asMap(json['destination']);
    final busMap = _asMap(json['bus']);
    final fareMap = _asMap(json['fare']);
    final availabilityMap = _asMap(json['availability']);

    final dep = DateTimeUtils.parseUtc(
          (originMap['departure_time'] ??
                  json['departure_time'] ??
                  segment['departure_time'] ??
                  json['scheduled_departure'])
              ?.toString(),
        ) ??
        DateTime.now().toUtc();

    final arr = DateTimeUtils.parseUtc(
          (destMap['arrival_time'] ??
                  json['arrival_time'] ??
                  segment['arrival_time'] ??
                  json['scheduled_arrival'])
              ?.toString(),
        ) ??
        dep;

    final durationStr = _resolveDuration(json, segment, dep, arr);

    final seatsRaw = availabilityMap['available_seats'] ??
        json['available_seats'] ??
        json['seats_left'] ??
        0;
    final availableSeats = seatsRaw is num
        ? seatsRaw.toInt()
        : int.tryParse(seatsRaw.toString()) ?? 0;

    final fareVal = CurrencyFormatter.parseAmount(
          fareMap['amount'] ??
              (json['fare'] is Map ? null : json['fare']) ??
              segment['fare'] ??
              json['price'] ??
              json['base_fare'],
        ) ??
        0;

    final originCity = (originMap['city'] ??
            segment['origin_city'] ??
            json['origin_city'] ??
            (json['origin'] is String ? json['origin'] : '') ??
            '')
        .toString();

    final destinationCity = (destMap['city'] ??
            segment['destination_city'] ??
            json['destination_city'] ??
            (json['destination'] is String ? json['destination'] : '') ??
            '')
        .toString();

    return TripSummaryModel(
      tripId: (json['trip_id'] ?? json['id'] ?? '').toString(),
      fromStopId:
          (segment['from_stop_id'] ?? json['from_stop_id'] ?? '').toString(),
      toStopId: (segment['to_stop_id'] ?? json['to_stop_id'] ?? '').toString(),
      originCity: originCity,
      destinationCity: destinationCity,
      originTerminalName:
          (originMap['terminal_name'] ?? json['origin_terminal_name'] ?? '')
              .toString(),
      destinationTerminalName: (destMap['terminal_name'] ??
              json['destination_terminal_name'] ??
              '')
          .toString(),
      departureTimeUtc: dep,
      arrivalTimeUtc: arr,
      durationText: durationStr,
      busType: (busMap['bus_type'] ??
              json['bus_type'] ??
              json['coach_class'] ??
              'STANDARD_AC')
          .toString(),
      busRegistration: (busMap['registration_number'] ??
              json['bus_registration'] ??
              json['vehicle_registration'] ??
              '')
          .toString(),
      availableSeats: availableSeats,
      fare: fareVal,
      currency: (fareMap['currency'] ?? json['currency'] ?? 'PKR').toString(),
      isPeakPricing: json['is_peak_pricing'] == true ||
          json['dynamic_fare_applied'] == true ||
          fareMap['is_peak_pricing'] == true,
      isSoldOutFlag: availabilityMap['is_sold_out'] == true ||
          json['is_sold_out'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'trip_id': tripId,
        'from_stop_id': fromStopId,
        'to_stop_id': toStopId,
        'origin': {
          'city': originCity,
          'terminal_name': originTerminalName,
          'departure_time': departureTimeUtc.toIso8601String(),
        },
        'destination': {
          'city': destinationCity,
          'terminal_name': destinationTerminalName,
          'arrival_time': arrivalTimeUtc.toIso8601String(),
        },
        'duration': durationText,
        'bus': {
          'bus_type': busType,
          'registration_number': busRegistration,
        },
        'availability': {
          'available_seats': availableSeats,
          'is_sold_out': isSoldOutFlag,
        },
        'fare': {
          'amount': fare,
          'currency': currency,
        },
        'is_peak_pricing': isPeakPricing,
      };

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const <String, dynamic>{};
  }

  static String _resolveDuration(
    Map<String, dynamic> json,
    Map<String, dynamic> segment,
    DateTime dep,
    DateTime arr,
  ) {
    final rawText = (json['duration'] ??
            segment['duration'] ??
            json['duration_display'])
        ?.toString();
    if (rawText != null && rawText.trim().isNotEmpty) {
      return rawText.trim();
    }
    final minsRaw = json['duration_minutes'] ?? segment['duration_minutes'];
    final mins = minsRaw is num
        ? minsRaw.toInt()
        : int.tryParse(minsRaw?.toString() ?? '') ??
            arr.difference(dep).inMinutes;
    if (mins <= 0) return '—';
    final h = mins ~/ 60;
    final m = mins % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }
}

class TripSearchPageModel extends TripSearchPage {
  const TripSearchPageModel({
    required List<TripSummaryModel> super.trips,
    required super.totalResults,
    required super.page,
    required super.hasMore,
  });

  factory TripSearchPageModel.fromJson(
    dynamic raw, {
    required int requestedPage,
    required int pageSize,
  }) {
    List<dynamic> rawList = const [];
    int total = 0;
    bool hasNext = false;

    if (raw is List) {
      rawList = raw;
      total = raw.length;
    } else if (raw is Map<String, dynamic>) {
      final candidate = raw['trips'] ?? raw['results'] ?? raw['items'];
      if (candidate is List) rawList = candidate;
      final totalRaw = raw['total_results'] ?? raw['count'] ?? rawList.length;
      total = totalRaw is num
          ? totalRaw.toInt()
          : int.tryParse(totalRaw.toString()) ?? rawList.length;
      hasNext = raw['next'] != null ||
          raw['has_next'] == true ||
          (requestedPage * pageSize) < total;
    }

    final models = rawList
        .whereType<Map<String, dynamic>>()
        .map(TripSummaryModel.fromJson)
        .toList(growable: false);

    return TripSearchPageModel(
      trips: models,
      totalResults: total,
      page: requestedPage,
      hasMore: hasNext || (models.length >= pageSize && models.length < total),
    );
  }
}
