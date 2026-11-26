import 'package:bus_app/core/constants/app_constants.dart';

/// Form input validators matching Functional Spec Section 5.
abstract final class Validators {
  static bool isValidPhoneOrEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return false;
    return isValidEmail(trimmed) || isValidPhone(trimmed);
  }

  static bool isValidEmail(String value) {
    return AppConstants.emailRegex.hasMatch(value.trim());
  }

  static bool isValidPhone(String value) {
    return AppConstants.phoneRegex.hasMatch(value.trim());
  }

  static bool isValidPkMobile(String value) {
    final compact = value.replaceAll(RegExp(r'[\s()-]'), '').trim();
    return AppConstants.pkMobileRegex.hasMatch(compact);
  }

  static bool isValidFullName(String value) {
    return value.trim().length >= 2;
  }

  static bool isValidPassword(String value) {
    return value.length >= 8 &&
        AppConstants.passwordLetterRegex.hasMatch(value) &&
        AppConstants.passwordDigitRegex.hasMatch(value);
  }

  static bool isValidCnicOrPassport(String value) {
    return AppConstants.cnicOrPassportRegex.hasMatch(value.trim());
  }

  static bool isValidAge(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return true;
    final parsed = int.tryParse(trimmed);
    return parsed != null && parsed >= 1 && parsed <= 120;
  }

  static bool isValidPnr(String value) {
    return AppConstants.pnrRegex.hasMatch(value.trim().toUpperCase());
  }
}
