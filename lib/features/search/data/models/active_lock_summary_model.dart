import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';

class ActiveLockSummaryModel extends ActiveLockSummary {
  const ActiveLockSummaryModel({
    required super.lockToken,
    required super.lockedUntilUtc,
    required super.tripId,
    required super.fromStopId,
    required super.toStopId,
    required super.seatNumbers,
    super.routeLabel,
  });

  static ActiveLockSummaryModel? tryFromJson(dynamic raw) {
    if (raw is! Map<String, dynamic>) return null;
    if (raw['has_active_lock'] == false) return null;

    final payload = raw['lock'] is Map<String, dynamic>
        ? raw['lock'] as Map<String, dynamic>
        : raw;

    final lockToken = (payload['lock_token'] ?? '').toString();
    final lockedUntil =
        DateTimeUtils.parseUtc(payload['locked_until']?.toString());
    if (lockToken.isEmpty || lockedUntil == null) return null;

    final seatNumbers = <String>[];
    final seatsRaw =
        payload['locked_seats'] ?? payload['seats'] ?? payload['seat_numbers'];
    if (seatsRaw is List) {
      for (final item in seatsRaw) {
        if (item is Map<String, dynamic>) {
          final numStr =
              (item['seat_number'] ?? item['number'] ?? item['seat_id'] ?? '')
                  .toString();
          if (numStr.isNotEmpty) seatNumbers.add(numStr);
        } else {
          final s = item.toString();
          if (s.isNotEmpty) seatNumbers.add(s);
        }
      }
    }

    final routeName = (payload['route_name'] ??
            payload['route'] ??
            _composeRoute(payload))
        .toString();

    return ActiveLockSummaryModel(
      lockToken: lockToken,
      lockedUntilUtc: lockedUntil,
      tripId: (payload['trip_id'] ?? '').toString(),
      fromStopId: (payload['from_stop'] ?? payload['from_stop_id'] ?? '')
          .toString(),
      toStopId:
          (payload['to_stop'] ?? payload['to_stop_id'] ?? '').toString(),
      seatNumbers: seatNumbers,
      routeLabel: routeName,
    );
  }

  static String _composeRoute(Map<String, dynamic> payload) {
    final from = payload['origin_city']?.toString() ?? '';
    final to = payload['destination_city']?.toString() ?? '';
    if (from.isNotEmpty && to.isNotEmpty) return '$from → $to';
    return '';
  }
}
