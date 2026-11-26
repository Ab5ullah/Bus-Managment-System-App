import 'package:equatable/equatable.dart';
import 'package:bus_app/core/constants/app_constants.dart';

/// Dynamic remote configuration loaded at launch via `GET /api/app-config/`.
class AppConfig extends Equatable {
  const AppConfig({
    required this.minSupportedAppVersion,
    required this.maxSeatsPerBooking,
    required this.seatLockDurationMinutes,
    required this.taxRatePercentage,
    required this.serviceFeeFixed,
    required this.cnicRequired,
    required this.supportedPaymentGateways,
    required this.currency,
    this.maintenanceMode = false,
  });

  final String minSupportedAppVersion;
  final int maxSeatsPerBooking;
  final int seatLockDurationMinutes;
  final double taxRatePercentage;
  final double serviceFeeFixed;
  final bool cnicRequired;
  final List<String> supportedPaymentGateways;
  final String currency;
  final bool maintenanceMode;

  static const AppConfig defaults = AppConfig(
    minSupportedAppVersion: '1.0.0',
    maxSeatsPerBooking: AppConstants.defaultMaxSeatsPerBooking,
    seatLockDurationMinutes: AppConstants.defaultSeatLockDurationMinutes,
    taxRatePercentage: 5.0,
    serviceFeeFixed: 50.0,
    cnicRequired: true,
    supportedPaymentGateways: [AppConstants.paymentMethodStripe],
    currency: AppConstants.currencyDefault,
    maintenanceMode: false,
  );

  /// Returns `true` when [currentVersion] is strictly lower than
  /// [minSupportedAppVersion] using semantic major.minor.patch comparison.
  bool isUpdateRequired(String currentVersion) {
    return compareVersions(currentVersion, minSupportedAppVersion) < 0;
  }

  /// Strictly respects CD-01: Stripe is the only supported payment method in v1.
  bool get isStripeEnabled => supportedPaymentGateways
      .map((e) => e.toUpperCase())
      .contains(AppConstants.paymentMethodStripe);

  static int compareVersions(String a, String b) {
    final partsA = _parseVersionParts(a);
    final partsB = _parseVersionParts(b);
    for (var i = 0; i < 3; i++) {
      if (partsA[i] != partsB[i]) {
        return partsA[i].compareTo(partsB[i]);
      }
    }
    return 0;
  }

  static List<int> _parseVersionParts(String version) {
    final clean = version.split('+').first.split('-').first.trim();
    final segments = clean.split('.');
    return List<int>.generate(3, (index) {
      if (index >= segments.length) return 0;
      return int.tryParse(segments[index]) ?? 0;
    });
  }

  @override
  List<Object?> get props => [
        minSupportedAppVersion,
        maxSeatsPerBooking,
        seatLockDurationMinutes,
        taxRatePercentage,
        serviceFeeFixed,
        cnicRequired,
        supportedPaymentGateways,
        currency,
        maintenanceMode,
      ];
}
