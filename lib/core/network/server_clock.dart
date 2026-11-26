import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks clock offset between the backend (`Date` HTTP response header) and
/// the local device clock so seat-hold countdowns never drift on skewed phones.
class ServerClock {
  Duration _offset = Duration.zero;

  Duration get offset => _offset;

  /// Updates the clock offset from an HTTP `Date` response header string.
  void updateFromHttpDateHeader(String? dateHeader) {
    if (dateHeader == null || dateHeader.trim().isEmpty) return;
    try {
      final serverUtc = HttpDate.parse(dateHeader.trim()).toUtc();
      _offset = serverUtc.difference(DateTime.now().toUtc());
    } catch (_) {
      // Ignore malformed Date headers gracefully.
    }
  }

  /// Current estimated UTC time aligned with the backend server.
  DateTime nowUtc() => DateTime.now().toUtc().add(_offset);

  /// Remaining seconds until [targetUtc] using server-aligned time.
  int remainingSecondsUntil(DateTime targetUtc) {
    final diff = targetUtc.toUtc().difference(nowUtc());
    return diff.isNegative ? 0 : diff.inSeconds;
  }
}

final serverClockProvider = Provider<ServerClock>((ref) => ServerClock());
