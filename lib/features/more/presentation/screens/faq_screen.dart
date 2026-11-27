import 'package:flutter/material.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';

/// SCR-071: Frequently Asked Questions accordion.
class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    final items = [
      (l10n.faq1Q, l10n.faq1A),
      (l10n.faq2Q, l10n.faq2A),
      (l10n.faq3Q, l10n.faq3A),
      (l10n.faq4Q, l10n.faq4A),
    ];

    return Scaffold(
      appBar: SafarAppBar(title: l10n.faqTitle),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = items[index];
          return Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              title: Text(item.$1, style: theme.textTheme.titleSmall),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Text(
                  item.$2,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: safar.mutedForeground,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
