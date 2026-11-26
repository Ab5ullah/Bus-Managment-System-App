import 'package:flutter/material.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';

/// Centralized reusable dialogs matching Functional Spec Section 8 (`D-01`..`D-10`).
abstract final class AppDialogs {
  /// Non-dismissible alert dialog (used for D-01 Session Expired, D-05 Hold Expired).
  static Future<void> showBlockingNotice(
    BuildContext context, {
    required String title,
    required String body,
    required String buttonLabel,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }

  /// Standard confirmation dialog returning `true` if confirmed.
  static Future<bool> showConfirmation(
    BuildContext context, {
    required String title,
    required String body,
    required String confirmLabel,
    String? cancelLabel,
    bool isDestructive = false,
  }) async {
    final l10n = context.l10n;
    final safar = context.safarColors;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelLabel ?? l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: isDestructive
                ? TextButton.styleFrom(foregroundColor: safar.danger)
                : null,
            child: Text(confirmLabel),
          ),
        ],
      ),
    );

    return result ?? false;
  }
}
