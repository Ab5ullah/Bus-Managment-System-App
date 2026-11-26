/// Application-wide constants, limits, validation patterns, and storage keys.
abstract final class AppConstants {
  static const String appName = 'SafarLine';
  static const String currencyDefault = 'PKR';

  // Booking & seat lock defaults (overridden dynamically by AppConfig)
  static const int defaultMaxSeatsPerBooking = 6;
  static const int defaultSeatLockDurationMinutes = 10;
  static const int lockWarningThresholdSeconds = 120;
  static const int seatMapAutoRefreshSeconds = 30;
  static const int paymentPollIntervalSeconds = 2;
  static const int paymentPollTimeoutSeconds = 60;
  static const int otpLength = 6;
  static const int otpValidityMinutes = 5;
  static const int otpResendCooldownSeconds = 60;
  static const int maxRecentLocations = 5;
  static const int searchDebounceMs = 300;
  static const int maxCancelReasonLength = 250;
  static const int defaultPageSize = 10;

  // Role & Payment rules (CD-01, CD-03)
  static const String customerRole = 'PASSENGER';
  static const String paymentMethodStripe = 'STRIPE';

  // Timezone: Asia/Karachi is fixed UTC+5 (Pakistan Standard Time, no DST)
  static const Duration karachiUtcOffset = Duration(hours: 5);

  // Network timeouts & retries
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);
  static const int maxGetRetries = 2;

  // Deep link scheme & store placeholders (O-20)
  static const String deepLinkScheme = 'safarline';
  static const String deepLinkHost = 'checkout';
  static const String checkoutReturnPath = '/checkout/return';
  static const String checkoutSuccessUrl =
      'safarline://checkout/return?status=success';
  static const String checkoutCancelUrl =
      'safarline://checkout/return?status=cancel';
  static const String androidStoreUrl =
      'https://play.google.com/store/apps/details?id=com.example.bus_app';
  static const String iosStoreUrl = 'https://apps.apple.com/';

  // Regular expressions from Functional Spec Section 5
  static final RegExp phoneRegex = RegExp(r'^[+]?[\d\s-]{10,20}$');
  static final RegExp pkMobileRegex = RegExp(r'^(\+92|0)?3\d{9}$');
  static final RegExp emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp passwordLetterRegex = RegExp(r'[A-Za-z]');
  static final RegExp passwordDigitRegex = RegExp(r'\d');
  static final RegExp cnicOrPassportRegex = RegExp(
    r'^(\d{5}-\d{7}-\d|\d{13}|(?=.*\d)[A-Za-z0-9]{6,20})$',
  );
  static final RegExp pnrRegex = RegExp(r'^[A-Z0-9]{6,10}$');

  // FlutterSecureStorage keys (strictly sensitive auth material)
  static const String secureKeyAccessToken = 'safarline_access_token';
  static const String secureKeyRefreshToken = 'safarline_refresh_token';
  static const String secureKeyUserJson = 'safarline_user_json';

  // SharedPreferences keys (non-sensitive configuration & caches)
  static const String prefKeyLocale = 'safarline_locale';
  static const String prefKeyThemeMode = 'safarline_theme_mode';
  static const String prefKeyOnboardingSeen = 'safarline_onboarding_seen';
  static const String prefKeyCachedAppConfig = 'safarline_cached_app_config';
  static const String prefKeyRecentLocations = 'safarline_recent_locations';
  static const String prefKeyWizardState = 'safarline_wizard_state';
  static const String prefKeyCachedPopularRoutes =
      'safarline_cached_popular_routes';
  static const String prefKeyCachedBookings = 'safarline_cached_bookings';
  static const String prefKeyCachedTicketsPrefix = 'safarline_cached_tickets_';
}
