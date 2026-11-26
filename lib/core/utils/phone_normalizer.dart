/// Normalizes Pakistani mobile phone numbers to `+92XXXXXXXXXX` before API submission
/// (Functional Spec Section 3 SCR-011 / TC-01).
abstract final class PhoneNormalizer {
  static String normalize(String input) {
    final compact = input.replaceAll(RegExp(r'[\s()-]'), '').trim();
    if (compact.isEmpty) return compact;

    if (compact.startsWith('+92')) {
      return compact;
    }
    if (compact.startsWith('0092')) {
      return '+${compact.substring(2)}';
    }
    if (compact.startsWith('92') && compact.length == 12) {
      return '+$compact';
    }
    if (compact.startsWith('03') && compact.length == 11) {
      return '+92${compact.substring(1)}';
    }
    if (compact.startsWith('3') && compact.length == 10) {
      return '+92$compact';
    }
    return compact;
  }

  /// Masks an identifier (phone or email) for display on OTP verification.
  static String maskIdentifier(String identifier) {
    final trimmed = identifier.trim();
    if (trimmed.contains('@')) {
      final parts = trimmed.split('@');
      final local = parts.first;
      final domain = parts.length > 1 ? parts[1] : '';
      if (local.length <= 2) return '***@$domain';
      return '${local.substring(0, 2)}***@$domain';
    }
    if (trimmed.length >= 7) {
      final prefix = trimmed.substring(0, 4);
      final suffix = trimmed.substring(trimmed.length - 3);
      return '$prefix••••$suffix';
    }
    return trimmed;
  }
}
