import 'package:flutter_test/flutter_test.dart';
import 'package:bus_app/core/config/app_config.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/utils/cnic_masker.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/utils/phone_normalizer.dart';
import 'package:bus_app/core/utils/validators.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formats PKR without decimals for whole amounts', () {
      expect(CurrencyFormatter.formatPkr(2500), 'PKR 2,500');
      expect(CurrencyFormatter.formatPkr('12500.00'), 'PKR 12,500');
    });

    test('formats PKR with 2 decimals when paise are non-zero', () {
      expect(CurrencyFormatter.formatPkr('2500.50'), 'PKR 2,500.50');
    });

    test('handles null or invalid amounts safely', () {
      expect(CurrencyFormatter.formatPkr(null), 'PKR 0');
      expect(CurrencyFormatter.formatPkr('invalid'), 'PKR 0');
    });
  });

  group('PhoneNormalizer', () {
    test('normalizes Pakistani 03XX format to +92XXXXXXXXXX', () {
      expect(PhoneNormalizer.normalize('03001234567'), '+923001234567');
      expect(PhoneNormalizer.normalize('0300-1234567'), '+923001234567');
      expect(PhoneNormalizer.normalize('3001234567'), '+923001234567');
      expect(PhoneNormalizer.normalize('+92 300 1234567'), '+923001234567');
    });

    test('masks email and phone identifiers', () {
      expect(PhoneNormalizer.maskIdentifier('sara@example.com'), 'sa***@example.com');
      expect(PhoneNormalizer.maskIdentifier('+923001234567'), '+923••••567');
    });
  });

  group('CnicMasker', () {
    test('masks 13-digit CNIC with and without dashes', () {
      expect(CnicMasker.mask('35202-1234567-1'), '35202-*******-1');
      expect(CnicMasker.mask('3520212345671'), '35202-*******-1');
    });
  });

  group('DateTimeUtils', () {
    test('converts UTC to Asia/Karachi UTC+5', () {
      final utc = DateTime.utc(2026, 11, 28, 4, 0);
      expect(DateTimeUtils.formatTime24(utc), '09:00');
    });

    test('formats countdown MM:SS safely', () {
      expect(DateTimeUtils.formatCountdown(600), '10:00');
      expect(DateTimeUtils.formatCountdown(119), '01:59');
      expect(DateTimeUtils.formatCountdown(-5), '00:00');
    });
  });

  group('Validators', () {
    test('validates password complexity (min 8, 1 letter, 1 digit)', () {
      expect(Validators.isValidPassword('Pass1234'), isTrue);
      expect(Validators.isValidPassword('pass123'), isFalse);
      expect(Validators.isValidPassword('PasswordOnly'), isFalse);
      expect(Validators.isValidPassword('12345678'), isFalse);
    });

    test('validates CNIC and Passport ID patterns', () {
      expect(Validators.isValidCnicOrPassport('35202-1234567-1'), isTrue);
      expect(Validators.isValidCnicOrPassport('3520212345671'), isTrue);
      expect(Validators.isValidCnicOrPassport('AB123456'), isTrue);
      expect(Validators.isValidCnicOrPassport('ABCDEF'), isFalse);
    });

    test('validates age and PNR', () {
      expect(Validators.isValidAge(''), isTrue);
      expect(Validators.isValidAge('28'), isTrue);
      expect(Validators.isValidAge('0'), isFalse);
      expect(Validators.isValidAge('121'), isFalse);
      expect(Validators.isValidPnr('PK8F3W9X'), isTrue);
      expect(Validators.isValidPnr('12'), isFalse);
    });
  });

  group('AppConfig & ApiEndpoints', () {
    test('detects required updates via semantic version comparison', () {
      const cfg = AppConfig(
        minSupportedAppVersion: '1.2.0',
        maxSeatsPerBooking: 6,
        seatLockDurationMinutes: 10,
        taxRatePercentage: 5,
        serviceFeeFixed: 50,
        cnicRequired: true,
        supportedPaymentGateways: ['STRIPE', 'JAZZCASH'],
        currency: 'PKR',
      );
      expect(cfg.isUpdateRequired('1.0.0'), isTrue);
      expect(cfg.isUpdateRequired('1.1.9'), isTrue);
      expect(cfg.isUpdateRequired('1.2.0'), isFalse);
      expect(cfg.isUpdateRequired('2.0.0'), isFalse);
      expect(cfg.isStripeEnabled, isTrue);
    });

    test('exposes centralized API endpoints', () {
      expect(ApiEndpoints.appConfig, '/api/app-config/');
      expect(ApiEndpoints.login, '/api/auth/login/');
      expect(ApiEndpoints.resendOtp, '/api/auth/resend-otp/');
      expect(ApiEndpoints.deleteAccount, '/api/accounts/delete-account/');
      expect(ApiEndpoints.popularRoutes, '/api/search/popular/');
      expect(ApiEndpoints.lockSeats, '/api/bookings/lock-seats/');
      expect(ApiEndpoints.bookingByPnr('PK8F3W9X'), '/api/bookings/PK8F3W9X/');
      expect(
        ApiEndpoints.publicAuthEndpoints.contains(ApiEndpoints.resendOtp),
        isTrue,
      );
    });
  });
}
