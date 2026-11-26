import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/cnic_masker.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/presentation/providers/booking_wizard_provider.dart';

final _savedPassengersBriefProvider =
    FutureProvider.autoDispose<List<SavedPassengerBrief>>((ref) async {
  final res = await ref.read(getSavedPassengersBriefUseCaseProvider).call();
  return res.when(
    success: (list) => list,
    failure: (f) {
      final l10n = AppLocalizations(ref.read(localeProvider));
      throw Exception(ErrorMessageMapper.resolve(f, l10n));
    },
  );
});

/// Bottom sheet companion picker for 1-tap autofill on Passenger Details.
Future<SavedPassengerBrief?> showSavedPassengerPickerSheet(
  BuildContext context,
) {
  return showModalBottomSheet<SavedPassengerBrief>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => const _SavedPassengerPickerBody(),
  );
}

class _SavedPassengerPickerBody extends ConsumerWidget {
  const _SavedPassengerPickerBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(_savedPassengersBriefProvider);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.5,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        builder: (context, scrollController) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.fillFromSavedPassenger,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.cancel),
                    ),
                  ],
                ),
              ),
              Divider(color: safar.border),
              Expanded(
                child: asyncList.when(
                  loading: () => ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: 3,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, _) => const SkeletonLoader(height: 58),
                  ),
                  error: (err, _) => ErrorView(
                    message: err.toString().replaceFirst('Exception: ', ''),
                    onRetry: () => ref.invalidate(_savedPassengersBriefProvider),
                  ),
                  data: (list) {
                    if (list.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l10n.noSavedPassengersYet,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: safar.mutedForeground,
                            ),
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => Divider(color: safar.border),
                      itemBuilder: (context, index) {
                        final p = list[index];
                        final genderLabel = switch (p.gender.toUpperCase()) {
                          'FEMALE' => l10n.genderFemale,
                          'OTHER' => l10n.genderOther,
                          _ => l10n.genderMale,
                        };
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                theme.colorScheme.primary.withValues(alpha: 0.12),
                            child: Icon(
                              Icons.person_outline_rounded,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          title: Text(p.fullName),
                          subtitle: Text(
                            [
                              genderLabel,
                              if (p.age != null) '${p.age}',
                              if (p.cnicOrId.isNotEmpty)
                                CnicMasker.mask(p.cnicOrId),
                            ].join(' · '),
                          ),
                          onTap: () => Navigator.of(context).pop(p),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
