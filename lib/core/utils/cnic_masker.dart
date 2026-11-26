/// Masks Pakistani CNIC numbers and passport IDs for display (`35202-*******-1`).
abstract final class CnicMasker {
  static String mask(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '—';
    final trimmed = raw.trim();
    final digits = trimmed.replaceAll('-', '');

    if (digits.length == 13 && RegExp(r'^\d{13}$').hasMatch(digits)) {
      return '${digits.substring(0, 5)}-*******-${digits.substring(12)}';
    }

    if (trimmed.length > 4) {
      final visibleStart = trimmed.substring(0, 2);
      final visibleEnd = trimmed.substring(trimmed.length - 2);
      return '$visibleStart${'*' * (trimmed.length - 4)}$visibleEnd';
    }

    return trimmed;
  }
}
