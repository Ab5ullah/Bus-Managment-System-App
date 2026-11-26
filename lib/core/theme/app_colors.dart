import 'package:flutter/material.dart';

/// Exact Light & Dark design tokens converted from `FLUTTER_APP_DESIGN_GUIDE.md`.
abstract final class AppColors {
  // Light Mode Palette
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightForeground = Color(0xFF0F172A);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF0E7166);
  static const Color lightPrimaryForeground = Color(0xFFFFFFFF);
  static const Color lightSecondary = Color(0xFFECF0F5);
  static const Color lightMuted = Color(0xFFEFF2F6);
  static const Color lightMutedForeground = Color(0xFF5A677B);
  static const Color lightBorder = Color(0xFFDCE2EA);
  static const Color lightDanger = Color(0xFFDC1840);
  static const Color lightStatusSuccess = Color(0xFF178C61);
  static const Color lightStatusWarning = Color(0xFFDC7A05);
  static const Color lightStatusInfo = Color(0xFF1D5BD6);

  // Dark Mode Palette
  static const Color darkBackground = Color(0xFF0B101B);
  static const Color darkForeground = Color(0xFFF1F5F9);
  static const Color darkCard = Color(0xFF111827);
  static const Color darkPrimary = Color(0xFF1FA391);
  static const Color darkPrimaryForeground = Color(0xFF0B111E);
  static const Color darkSecondary = Color(0xFF1E2736);
  static const Color darkMuted = Color(0xFF1C2432);
  static const Color darkMutedForeground = Color(0xFF94A3B8);
  static const Color darkBorder = Color(0xFF232D3F);
  static const Color darkDanger = Color(0xFFE33B5D);
  static const Color darkStatusSuccess = Color(0xFF2AC089);
  static const Color darkStatusWarning = Color(0xFFF5A623);
  static const Color darkStatusInfo = Color(0xFF4B8AF4);

  // Seat & Status Specific Tokens
  static const Color statusNeutral = Color(0xFF64748B);

  static const Color seatSelectedFill = Color(0xFF4F46E5);
  static const Color seatSelectedBorder = Color(0xFF4338CA);

  static const Color lightSeatAvailableBorder = Color(0xFF10B981);
  static const Color lightSeatAvailableFill = Color(0xFFECFDF5);
  static const Color darkSeatAvailableBorder = Color(0xFF10B981);
  static const Color darkSeatAvailableFill = Color(0xFF065F46);

  static const Color lightLadiesBorder = Color(0xFFD946EF);
  static const Color lightLadiesFill = Color(0xFFFDF4FF);
  static const Color darkLadiesBorder = Color(0xFFA21CAF);
  static const Color darkLadiesFill = Color(0xFF4A044E);
}
