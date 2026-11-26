import 'package:flutter/material.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';

/// Inline alert banner for Auth screens (info prompts and error banners).
class AuthMessageBanner extends StatelessWidget {
  const AuthMessageBanner._({
    required this.message,
    required this.isError,
  });

  const AuthMessageBanner.error(String message)
      : this._(message: message, isError: true);

  const AuthMessageBanner.info(String message)
      : this._(message: message, isError: false);

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final color = isError ? safar.danger : theme.colorScheme.primary;
    final icon = isError
        ? Icons.error_outline_rounded
        : Icons.info_outline_rounded;

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: AppRadii.control,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isError ? color : theme.colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
