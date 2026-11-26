import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';

/// Maps backend error codes and failure types to localized user-facing copy,
/// falling back to the backend `message` only when no specific mapping exists
/// (Functional Spec Section 9).
abstract final class ErrorMessageMapper {
  static String resolve(Failure failure, AppLocalizations l10n) {
    if (failure is NetworkFailure) {
      return l10n.errorOffline;
    }
    if (failure is TimeoutFailure) {
      return l10n.errorTimeout;
    }
    if (failure is RateLimitFailure || failure.statusCode == 429) {
      return l10n.errorRateLimit;
    }
    if (failure is UpgradeRequiredFailure || failure.statusCode == 426) {
      return l10n.updateRequiredBody;
    }

    final code = (failure.code ?? '').toUpperCase();

    return switch (code) {
      'INVALID_CREDENTIALS' ||
      'AUTHENTICATION_FAILED' =>
        l10n.errorWrongCredentials,
      'ACCOUNT_LOCKED' => l10n.errorAccountLocked,
      'ACCOUNT_NOT_VERIFIED' ||
      'USER_NOT_VERIFIED' ||
      'OTP_NOT_VERIFIED' =>
        l10n.dialogVerifyAccountBody,
      'INVALID_OTP' || 'EXPIRED_OTP' => l10n.errorInvalidOtp,
      'OTP_THROTTLED' || 'TOO_MANY_OTP_ATTEMPTS' => l10n.otpTooManyAttempts,
      'SEAT_ALREADY_LOCKED' ||
      'SEAT_UNAVAILABLE' ||
      'CONFLICT' =>
        l10n.errorSeatTaken,
      'BUSINESS_LOGIC_ERROR' =>
        failure.message.isNotEmpty ? failure.message : l10n.errorServer,
      'LOCK_EXPIRED' => l10n.errorHoldExpired,
      'BOOKING_CUTOFF' => l10n.errorBookingCutoff,
      'BOOKING_EXPIRED' => l10n.errorBookingExpired,
      'INVALID_COUPON' => l10n.errorInvalidCoupon,
      'NOT_FOUND' => l10n.errorNotFound,
      'NON_CUSTOMER_ROLE' => l10n.errorNonCustomerRole,
      _ => _fallbackForStatus(failure, l10n),
    };
  }

  static String _fallbackForStatus(Failure failure, AppLocalizations l10n) {
    final status = failure.statusCode ?? 0;
    if (status >= 500) {
      return l10n.errorServer;
    }
    if (status == 409) {
      return l10n.errorSeatTaken;
    }
    if (status == 403) {
      return l10n.errorForbidden;
    }
    if (failure.message.trim().isNotEmpty) {
      return failure.message;
    }
    return l10n.errorServer;
  }
}
