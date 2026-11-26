import 'package:flutter/material.dart';
import 'package:bus_app/core/theme/app_colors.dart';

/// Custom semantic theme tokens extending Material [ThemeData] for SafarLine.
class SafarThemeExtension extends ThemeExtension<SafarThemeExtension> {
  const SafarThemeExtension({
    required this.muted,
    required this.mutedForeground,
    required this.border,
    required this.secondarySurface,
    required this.statusSuccess,
    required this.statusWarning,
    required this.statusInfo,
    required this.statusNeutral,
    required this.danger,
    required this.ladiesBorder,
    required this.ladiesFill,
    required this.seatSelectedFill,
    required this.seatSelectedBorder,
    required this.seatAvailableBorder,
    required this.seatAvailableFill,
  });

  final Color muted;
  final Color mutedForeground;
  final Color border;
  final Color secondarySurface;
  final Color statusSuccess;
  final Color statusWarning;
  final Color statusInfo;
  final Color statusNeutral;
  final Color danger;
  final Color ladiesBorder;
  final Color ladiesFill;
  final Color seatSelectedFill;
  final Color seatSelectedBorder;
  final Color seatAvailableBorder;
  final Color seatAvailableFill;

  static const SafarThemeExtension light = SafarThemeExtension(
    muted: AppColors.lightMuted,
    mutedForeground: AppColors.lightMutedForeground,
    border: AppColors.lightBorder,
    secondarySurface: AppColors.lightSecondary,
    statusSuccess: AppColors.lightStatusSuccess,
    statusWarning: AppColors.lightStatusWarning,
    statusInfo: AppColors.lightStatusInfo,
    statusNeutral: AppColors.statusNeutral,
    danger: AppColors.lightDanger,
    ladiesBorder: AppColors.lightLadiesBorder,
    ladiesFill: AppColors.lightLadiesFill,
    seatSelectedFill: AppColors.seatSelectedFill,
    seatSelectedBorder: AppColors.seatSelectedBorder,
    seatAvailableBorder: AppColors.lightSeatAvailableBorder,
    seatAvailableFill: AppColors.lightSeatAvailableFill,
  );

  static const SafarThemeExtension dark = SafarThemeExtension(
    muted: AppColors.darkMuted,
    mutedForeground: AppColors.darkMutedForeground,
    border: AppColors.darkBorder,
    secondarySurface: AppColors.darkSecondary,
    statusSuccess: AppColors.darkStatusSuccess,
    statusWarning: AppColors.darkStatusWarning,
    statusInfo: AppColors.darkStatusInfo,
    statusNeutral: AppColors.statusNeutral,
    danger: AppColors.darkDanger,
    ladiesBorder: AppColors.darkLadiesBorder,
    ladiesFill: AppColors.darkLadiesFill,
    seatSelectedFill: AppColors.seatSelectedFill,
    seatSelectedBorder: AppColors.seatSelectedBorder,
    seatAvailableBorder: AppColors.darkSeatAvailableBorder,
    seatAvailableFill: AppColors.darkSeatAvailableFill,
  );

  @override
  SafarThemeExtension copyWith({
    Color? muted,
    Color? mutedForeground,
    Color? border,
    Color? secondarySurface,
    Color? statusSuccess,
    Color? statusWarning,
    Color? statusInfo,
    Color? statusNeutral,
    Color? danger,
    Color? ladiesBorder,
    Color? ladiesFill,
    Color? seatSelectedFill,
    Color? seatSelectedBorder,
    Color? seatAvailableBorder,
    Color? seatAvailableFill,
  }) {
    return SafarThemeExtension(
      muted: muted ?? this.muted,
      mutedForeground: mutedForeground ?? this.mutedForeground,
      border: border ?? this.border,
      secondarySurface: secondarySurface ?? this.secondarySurface,
      statusSuccess: statusSuccess ?? this.statusSuccess,
      statusWarning: statusWarning ?? this.statusWarning,
      statusInfo: statusInfo ?? this.statusInfo,
      statusNeutral: statusNeutral ?? this.statusNeutral,
      danger: danger ?? this.danger,
      ladiesBorder: ladiesBorder ?? this.ladiesBorder,
      ladiesFill: ladiesFill ?? this.ladiesFill,
      seatSelectedFill: seatSelectedFill ?? this.seatSelectedFill,
      seatSelectedBorder: seatSelectedBorder ?? this.seatSelectedBorder,
      seatAvailableBorder: seatAvailableBorder ?? this.seatAvailableBorder,
      seatAvailableFill: seatAvailableFill ?? this.seatAvailableFill,
    );
  }

  @override
  SafarThemeExtension lerp(
    covariant ThemeExtension<SafarThemeExtension>? other,
    double t,
  ) {
    if (other is! SafarThemeExtension) return this;
    return SafarThemeExtension(
      muted: Color.lerp(muted, other.muted, t)!,
      mutedForeground: Color.lerp(mutedForeground, other.mutedForeground, t)!,
      border: Color.lerp(border, other.border, t)!,
      secondarySurface:
          Color.lerp(secondarySurface, other.secondarySurface, t)!,
      statusSuccess: Color.lerp(statusSuccess, other.statusSuccess, t)!,
      statusWarning: Color.lerp(statusWarning, other.statusWarning, t)!,
      statusInfo: Color.lerp(statusInfo, other.statusInfo, t)!,
      statusNeutral: Color.lerp(statusNeutral, other.statusNeutral, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      ladiesBorder: Color.lerp(ladiesBorder, other.ladiesBorder, t)!,
      ladiesFill: Color.lerp(ladiesFill, other.ladiesFill, t)!,
      seatSelectedFill:
          Color.lerp(seatSelectedFill, other.seatSelectedFill, t)!,
      seatSelectedBorder:
          Color.lerp(seatSelectedBorder, other.seatSelectedBorder, t)!,
      seatAvailableBorder:
          Color.lerp(seatAvailableBorder, other.seatAvailableBorder, t)!,
      seatAvailableFill:
          Color.lerp(seatAvailableFill, other.seatAvailableFill, t)!,
    );
  }
}

extension SafarThemeContext on BuildContext {
  SafarThemeExtension get safarColors =>
      Theme.of(this).extension<SafarThemeExtension>() ??
      SafarThemeExtension.light;
}
