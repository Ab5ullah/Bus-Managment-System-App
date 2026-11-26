import 'package:flutter/material.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/features/search/domain/entities/search_enums.dart';

/// Explicit selection wrapper distinguishing sheet dismissal (`null`) from
/// selecting `"Any"` (`BusClassSelection(null)`).
class BusClassSelection {
  const BusClassSelection(this.busClass);
  final BusClass? busClass;
}

/// Bottom sheet selector for optional Bus Class filter on Home (SCR-020).
Future<BusClassSelection?> showBusClassBottomSheet(
  BuildContext context, {
  BusClass? current,
}) {
  return showModalBottomSheet<BusClassSelection>(
    context: context,
    builder: (ctx) => _BusClassSheetContent(current: current),
  );
}

class _BusClassSheetContent extends StatelessWidget {
  const _BusClassSheetContent({this.current});

  final BusClass? current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    final options = <(BusClass?, String)>[
      (null, l10n.busClassAny),
      (BusClass.standardAc, l10n.busClassStandardAc),
      (BusClass.executive, l10n.busClassExecutive),
      (BusClass.luxury, l10n.busClassLuxury),
      (BusClass.sleeper, l10n.busClassSleeper),
    ];

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 8),
            child: Text(
              l10n.busClassLabel,
              style: theme.textTheme.titleLarge,
            ),
          ),
          Divider(color: safar.border),
          ...options.map((entry) {
            final selected = entry.$1 == current;
            return ListTile(
              title: Text(entry.$2),
              trailing: selected
                  ? Icon(Icons.check_rounded, color: theme.colorScheme.primary)
                  : null,
              onTap: () => Navigator.of(context).pop(BusClassSelection(entry.$1)),
            );
          }),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
