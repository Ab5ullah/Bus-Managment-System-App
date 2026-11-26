import 'package:intl/intl.dart';
import 'package:bus_app/core/constants/app_constants.dart';

/// Date and time helpers converting backend UTC timestamps into `Asia/Karachi`
/// (UTC+5) display strings and formatting `MM:SS` countdown timers.
abstract final class DateTimeUtils {
  static DateTime toKarachi(DateTime dateTime) {
    return dateTime.toUtc().add(AppConstants.karachiUtcOffset);
  }

  static DateTime? parseUtc(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return null;
    return parsed.isUtc ? parsed : parsed.toUtc();
  }

  /// Formats e.g. `09:00` in Asia/Karachi time.
  static String formatTime24(DateTime dateTime) {
    final pk = toKarachi(dateTime);
    return DateFormat('HH:mm', 'en_US').format(pk);
  }

  /// Formats e.g. `Fri, 28 Nov` in Asia/Karachi time.
  static String formatShortDate(DateTime dateTime, {String locale = 'en'}) {
    final pk = toKarachi(dateTime);
    return DateFormat('EEE, d MMM', locale).format(pk);
  }

  /// Formats e.g. `28 Nov 2026, 09:00` in Asia/Karachi time.
  static String formatDateTime(DateTime dateTime, {String locale = 'en'}) {
    final pk = toKarachi(dateTime);
    return DateFormat('d MMM y, HH:mm', locale).format(pk);
  }

  /// Formats API query date `YYYY-MM-DD`.
  static String formatApiDate(DateTime dateTime) {
    return DateFormat('yyyy-MM-dd', 'en_US').format(dateTime);
  }

  /// Formats remaining seconds as `MM:SS` (e.g. `09:45`).
  static String formatCountdown(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
