import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/features/routes/domain/entities/terminal.dart';

class TerminalCard extends StatelessWidget {
  const TerminalCard({
    super.key,
    required this.terminal,
    this.onTap,
  });

  final Terminal terminal;
  final VoidCallback? onTap;

  Future<void> _openMaps() async {
    if (!terminal.hasCoordinates) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${terminal.latitude},${terminal.longitude}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final l10n = context.l10n;
    final primary = theme.colorScheme.primary;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.card,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      terminal.name,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: safar.secondarySurface,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      terminal.code,
                      style: AppTypography.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                terminal.city,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (terminal.address.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  terminal.address,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: safar.mutedForeground,
                  ),
                ),
              ],
              if (terminal.hasCoordinates) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: _openMaps,
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: Text(l10n.openInMaps),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
