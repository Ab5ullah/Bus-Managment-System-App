import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/cnic_masker.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';
import 'package:bus_app/features/profile/presentation/providers/profile_provider.dart';

/// SCR-052: Saved Passengers — companion directory with add (`+`), edit, swipe
/// or menu delete (`D-10` confirmation), and offline cached fallback.
class SavedPassengersScreen extends ConsumerWidget {
  const SavedPassengersScreen({super.key});

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    SavedPassenger? existing,
  }) async {
    final l10n = context.l10n;
    final saved = await context.push<bool>(
      AppRoutes.editSavedPassenger,
      extra: existing,
    );
    if (saved == true && context.mounted) {
      await ref.read(savedPassengersProvider.notifier).load(l10n: l10n);
    }
  }

  Future<bool> _confirmAndDelete(
    BuildContext context,
    WidgetRef ref,
    SavedPassenger passenger,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialogs.showConfirmation(
      context,
      title: l10n.dialogDeletePassengerTitle,
      body:
          '${l10n.deletePassengerPrefix} ${passenger.fullName} ${l10n.deletePassengerSuffix}',
      confirmLabel: l10n.dialogDelete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return false;

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return false;
    }

    final res = await ref
        .read(deleteSavedPassengerUseCaseProvider)
        .call(passenger.id);
    if (!context.mounted) return false;

    return res.when(
      success: (_) {
        ref
            .read(savedPassengersProvider.notifier)
            .removeLocally(passenger.id);
        AppSnackbar.showSuccess(context, l10n.savedPassengerDeletedSuccess);
        return true;
      },
      failure: (failure) {
        AppSnackbar.showError(
          context,
          ErrorMessageMapper.resolve(failure, l10n),
        );
        return false;
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final auth = ref.watch(authSessionProvider);

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: SafarAppBar(title: l10n.savedPassengersTitle),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: PrimaryButton(
              label: l10n.logIn,
              onPressed: () => context.push(
                AppRoutes.login,
                extra: const LoginRouteArgs(
                  returnTo: AppRoutes.savedPassengers,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final state = ref.watch(savedPassengersProvider);
    final safar = context.safarColors;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: SafarAppBar(
        title: l10n.savedPassengersTitle,
        actions: [
          IconButton(
            onPressed: () => _openForm(context, ref),
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.addPassengerTitle,
          ),
        ],
      ),
      body: Column(
        children: [
          if (state.isShowingCached)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: safar.secondarySurface,
              child: Text(
                l10n.showingOfflineCached,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: safar.mutedForeground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Expanded(
            child: _buildContent(context, ref, l10n, state),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    SavedPassengersState state,
  ) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    if (state.isLoading && state.passengers.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const SkeletonLoader(height: 76),
      );
    }

    if (state.errorMessage != null && state.passengers.isEmpty) {
      return ErrorView(
        message: state.errorMessage!,
        onRetry: () =>
            ref.read(savedPassengersProvider.notifier).load(l10n: l10n),
      );
    }

    if (state.passengers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.group_add_outlined,
                      size: 44,
                      color: safar.mutedForeground,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.noSavedPassengersYet,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.noSavedPassengersBody,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: safar.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 18),
                    PrimaryButton(
                      label: l10n.addPassengerTitle,
                      onPressed: () => _openForm(context, ref),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(savedPassengersProvider.notifier).load(l10n: l10n),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: state.passengers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final p = state.passengers[index];
          final subtitleParts = <String>[
            p.gender,
            if (p.age != null) '${p.age} ${l10n.yearsSuffix}',
            if (p.cnicOrId.isNotEmpty) CnicMasker.mask(p.cnicOrId),
          ];

          return Dismissible(
            key: ValueKey('saved_passenger_${p.id}'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: AlignmentDirectional.centerEnd,
              padding: const EdgeInsetsDirectional.only(end: 20),
              decoration: BoxDecoration(
                color: safar.danger,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.delete_outline, color: Colors.white),
            ),
            confirmDismiss: (_) => _confirmAndDelete(context, ref, p),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: () => _openForm(context, ref, existing: p),
                leading: CircleAvatar(
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.12),
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
                title: Text(p.fullName, style: theme.textTheme.titleSmall),
                subtitle: Text(
                  subtitleParts.join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: safar.mutedForeground,
                  ),
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'edit') {
                      await _openForm(context, ref, existing: p);
                    } else if (value == 'delete') {
                      await _confirmAndDelete(context, ref, p);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(l10n.editTooltip),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        l10n.dialogDelete,
                        style: TextStyle(color: safar.danger),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
