import 'package:flutter/foundation.dart';

/// Centralized API endpoint definitions for the SafarLine Passenger backend.
///
/// All endpoint paths follow the Django REST API (`/api/...`) defined in the
/// functional specification. Override the host at build/run time using
/// `--dart-define=BASE_URL=https://api.safarline.pk`.
abstract final class ApiEndpoints {
  static const String _envBaseUrl = String.fromEnvironment('BASE_URL');

  /// Base URL for all Dio requests.
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.endsWith('/')
          ? _envBaseUrl.substring(0, _envBaseUrl.length - 1)
          : _envBaseUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  // ---------------------------------------------------------------------------
  // App Config
  // ---------------------------------------------------------------------------
  static const String appConfig = '/api/app-config/';

  // ---------------------------------------------------------------------------
  // Authentication
  // ---------------------------------------------------------------------------
  static const String register = '/api/auth/register/';
  static const String verifyOtp = '/api/auth/verify-otp/';
  static const String resendOtp = '/api/auth/resend-otp/';
  static const String login = '/api/auth/login/';
  static const String refreshToken = '/api/auth/refresh/';
  static const String logout = '/api/auth/logout/';
  static const String passwordResetRequest = '/api/auth/password-reset-request/';
  static const String passwordResetConfirm = '/api/auth/password-reset-confirm/';

  // ---------------------------------------------------------------------------
  // Account & Saved Passengers
  // ---------------------------------------------------------------------------
  static const String profile = '/api/accounts/profile/';
  static const String deleteAccount = '/api/accounts/delete-account/';
  static const String savedPassengers = '/api/accounts/saved-passengers/';
  static String savedPassengerById(String id) =>
      '/api/accounts/saved-passengers/$id/';

  // ---------------------------------------------------------------------------
  // Routes & Terminals
  // ---------------------------------------------------------------------------
  static const String terminals = '/api/routes/terminals/';
  static const String routes = '/api/routes/';
  static String routeById(String id) => '/api/routes/$id/';

  // ---------------------------------------------------------------------------
  // Trip Search & Seat Map
  // ---------------------------------------------------------------------------
  static const String popularRoutes = '/api/search/popular/';
  static const String searchTrips = '/api/search/trips/';
  static String tripSeatMap(String tripId) =>
      '/api/search/trips/$tripId/seat-map/';

  // ---------------------------------------------------------------------------
  // Bookings & Seat Locks
  // ---------------------------------------------------------------------------
  static const String bookings = '/api/bookings/';
  static const String lockSeats = '/api/bookings/lock-seats/';
  static const String unlockSeats = '/api/bookings/unlock-seats/';
  static const String activeLock = '/api/bookings/active-lock/';
  static const String createBooking = '/api/bookings/create/';
  static String bookingByPnr(String pnr) => '/api/bookings/$pnr/';

  // ---------------------------------------------------------------------------
  // Promotions
  // ---------------------------------------------------------------------------
  static const String validateCoupon = '/api/promotions/validate-coupon/';

  // ---------------------------------------------------------------------------
  // Payments & Receipts
  // ---------------------------------------------------------------------------
  static const String initiatePayment = '/api/payments/initiate/';
  static const String verifyStripeSession =
      '/api/payments/verify-stripe-session/';
  static const String confirmMockPayment = '/api/payments/confirm-mock/';
  static String paymentsByBooking(String pnr) => '/api/payments/booking/$pnr/';
  static String paymentReceipt(String receiptNumber) =>
      '/api/payments/receipt/$receiptNumber/';

  // ---------------------------------------------------------------------------
  // Tickets & Boarding Passes
  // ---------------------------------------------------------------------------
  static String ticketsByBooking(String pnr) => '/api/tickets/booking/$pnr/';
  static String ticketPdf(String ticketNumber) =>
      '/api/tickets/$ticketNumber/pdf/';

  // ---------------------------------------------------------------------------
  // Cancellations & Refunds
  // ---------------------------------------------------------------------------
  static const String cancellationPolicies = '/api/cancellations/policies/';
  static const String cancellationEstimate = '/api/cancellations/estimate/';
  static const String cancelBooking = '/api/cancellations/cancel-booking/';
  static const String cancelSeats = '/api/cancellations/cancel-seats/';
  static String refundsByBooking(String pnr) =>
      '/api/cancellations/refunds/$pnr/';

  /// Endpoints that must never trigger a bearer refresh cycle.
  static const Set<String> publicAuthEndpoints = {
    login,
    register,
    verifyOtp,
    resendOtp,
    refreshToken,
    passwordResetRequest,
    passwordResetConfirm,
    appConfig,
  };
}
