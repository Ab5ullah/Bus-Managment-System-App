import 'package:flutter/material.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';

/// GC-05: Standardized 4-second snackbar feedback helper.
abstract final class AppSnackbar {
  static void showInfo(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) {
    _show(context, message: message, action: action);
  }

  static void showSuccess(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) {
    _show(
      context,
      message: message,
      backgroundColor: context.safarColors.statusSuccess,
      action: action,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) {
    _show(
      context,
      message: message,
      backgroundColor: context.safarColors.danger,
      action: action,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    Color? backgroundColor,
    SnackBarAction? action,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
          duration: const Duration(seconds: 4),
          action: action,
        ),
      );
  }
}
