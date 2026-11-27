/// Centralized route path constants for all screens (`SCR-001`..`SCR-073`).
abstract final class AppRoutes {
  // Bootstrap (Module 1)
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String updateRequired = '/update-required';
  static const String maintenance = '/maintenance';

  // Primary Bottom Tabs
  static const String home = '/';
  static const String routes = '/routes';
  static const String myBookings = '/bookings';
  static const String more = '/more';

  // Auth (Module 2)
  static const String login = '/login';
  static const String register = '/register';
  static const String verifyOtp = '/verify-otp';
  static const String forgotPasswordRequest = '/forgot-password';
  static const String forgotPasswordReset = '/forgot-password/reset';

  // Search & Routes (Module 3)
  static const String locationPicker = '/search/location';
  static const String searchResults = '/search/results';
  static const String terminals = '/terminals';

  // Booking Wizard & Payment (Modules 4 & 5)
  static const String seatSelection = '/booking/seats';
  static const String passengerDetails = '/booking/passengers';
  static const String payment = '/booking/payment';
  static const String stripeCheckout = '/booking/payment/checkout';
  static const String checkoutReturn = '/checkout/return';

  // Bookings, Tickets & Cancellations (Module 6)
  static const String pnrLookup = '/bookings/lookup';
  static const String bookingDetail = '/bookings/:pnr';
  static String bookingDetailPath(String pnr) =>
      '/bookings/${Uri.encodeComponent(pnr)}';
  static const String tickets = '/bookings/:pnr/tickets';
  static String ticketsPath(String pnr) =>
      '/bookings/${Uri.encodeComponent(pnr)}/tickets';
  static const String cancelBooking = '/bookings/:pnr/cancel';
  static String cancelBookingPath(String pnr) =>
      '/bookings/${Uri.encodeComponent(pnr)}/cancel';
  static const String cancelSeats = '/bookings/:pnr/cancel-seats';
  static String cancelSeatsPath(String pnr) =>
      '/bookings/${Uri.encodeComponent(pnr)}/cancel-seats';
  static const String refundHistory = '/bookings/:pnr/refunds';
  static String refundHistoryPath(String pnr) =>
      '/bookings/${Uri.encodeComponent(pnr)}/refunds';

  // Profile & More (Module 7)
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String savedPassengers = '/saved-passengers';
  static const String editSavedPassenger = '/saved-passengers/edit';
  static const String settings = '/settings';
  static const String faq = '/more/faq';
  static const String contactSupport = '/more/contact';
  static const String termsPolicy = '/more/terms';
}
