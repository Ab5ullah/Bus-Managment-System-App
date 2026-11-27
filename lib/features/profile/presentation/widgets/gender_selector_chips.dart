import 'package:flutter/material.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';

/// Shared segmented selector for `MALE`, `FEMALE`, and `OTHER` across forms.
class GenderSelectorChips extends StatelessWidget {
  const GenderSelectorChips({
    super.key,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
  });

  final String selected;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    final options = [
      ('MALE', l10n.genderMale),
      ('FEMALE', l10n.genderFemale),
      ('OTHER', l10n.genderOther),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.genderLabel,
          style: theme.textTheme.labelMedium?.copyWith(
            color: safar.mutedForeground,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: options.map((entry) {
            final value = entry.$1;
            final label = entry.$2;
            final isSelected = selected.toUpperCase() == value;
            return Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  end: value == 'OTHER' ? 0 : 8,
                ),
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: enabled ? () => onSelected(value) : null,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: isSelected
                          ? theme.colorScheme.primary
                          : Colors.transparent,
                      foregroundColor: isSelected
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurface,
                      side: BorderSide(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : safar.border,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadii.control,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            );
          }).toList(growable: false),
        ),
      ],
    );
  }
}
