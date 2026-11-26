import 'package:bus_app/core/config/app_config.dart';
import 'package:bus_app/core/constants/app_constants.dart';

class AppConfigModel extends AppConfig {
  const AppConfigModel({
    required super.minSupportedAppVersion,
    required super.maxSeatsPerBooking,
    required super.seatLockDurationMinutes,
    required super.taxRatePercentage,
    required super.serviceFeeFixed,
    required super.cnicRequired,
    required super.supportedPaymentGateways,
    required super.currency,
    super.maintenanceMode,
  });

  factory AppConfigModel.fromJson(Map<String, dynamic> json) {
    final gatewaysRaw = json['supported_payment_gateways'];
    final gateways = gatewaysRaw is List
        ? gatewaysRaw.map((e) => e.toString()).toList(growable: false)
        : const [AppConstants.paymentMethodStripe];

    return AppConfigModel(
      minSupportedAppVersion:
          json['min_supported_app_version']?.toString() ?? '1.0.0',
      maxSeatsPerBooking: _parseInt(
        json['max_seats_per_booking'],
        AppConstants.defaultMaxSeatsPerBooking,
      ),
      seatLockDurationMinutes: _parseInt(
        json['seat_lock_duration_minutes'],
        AppConstants.defaultSeatLockDurationMinutes,
      ),
      taxRatePercentage: _parseDouble(json['tax_rate_percentage'], 5.0),
      serviceFeeFixed: _parseDouble(json['service_fee_fixed'], 50.0),
      cnicRequired: _parseBool(json['cnic_required'], true),
      supportedPaymentGateways: gateways,
      currency:
          json['currency']?.toString() ?? AppConstants.currencyDefault,
      maintenanceMode: _parseBool(json['maintenance_mode'], false),
    );
  }

  Map<String, dynamic> toJson() => {
        'min_supported_app_version': minSupportedAppVersion,
        'max_seats_per_booking': maxSeatsPerBooking,
        'seat_lock_duration_minutes': seatLockDurationMinutes,
        'tax_rate_percentage': taxRatePercentage,
        'service_fee_fixed': serviceFeeFixed,
        'cnic_required': cnicRequired,
        'supported_payment_gateways': supportedPaymentGateways,
        'currency': currency,
        'maintenance_mode': maintenanceMode,
      };

  static int _parseInt(dynamic val, int fallback) {
    if (val is int) return val;
    if (val is num) return val.toInt();
    return int.tryParse(val?.toString() ?? '') ?? fallback;
  }

  static double _parseDouble(dynamic val, double fallback) {
    if (val is double) return val;
    if (val is num) return val.toDouble();
    return double.tryParse(val?.toString() ?? '') ?? fallback;
  }

  static bool _parseBool(dynamic val, bool fallback) {
    if (val is bool) return val;
    if (val is String) {
      if (val.toLowerCase() == 'true') return true;
      if (val.toLowerCase() == 'false') return false;
    }
    return fallback;
  }
}
