import 'package:intl/intl.dart';
import 'package:bus_app/core/constants/app_constants.dart';

/// Money formatting helpers following SafarLine conventions:
/// `PKR 2,500` (thousands separators, no decimals unless non-zero paise).
abstract final class CurrencyFormatter {
  static final NumberFormat _wholeFormat = NumberFormat('#,##0', 'en_US');
  static final NumberFormat _decimalFormat = NumberFormat('#,##0.00', 'en_US');

  static String formatPkr(
    Object? amount, {
    String currency = AppConstants.currencyDefault,
  }) {
    final numeric = parseAmount(amount);
    if (numeric == null) return '$currency 0';
    final hasFractional = (numeric - numeric.truncateToDouble()).abs() >= 0.005;
    final formatted = hasFractional
        ? _decimalFormat.format(numeric)
        : _wholeFormat.format(numeric.round());
    return '$currency $formatted';
  }

  static double? parseAmount(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    final cleaned = value.toString().replaceAll(',', '').trim();
    return double.tryParse(cleaned);
  }
}
