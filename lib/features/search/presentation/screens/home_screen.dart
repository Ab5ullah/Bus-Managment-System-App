import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/search/domain/entities/search_enums.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/presentation/providers/search_provider.dart';
import 'package:bus_app/features/search/presentation/widgets/active_lock_resume_banner.dart';
import 'package:bus_app/features/search/presentation/widgets/bus_class_sheet.dart';
import 'package:bus_app/features/search/presentation/widgets/popular_route_card.dart';

/// SCR-020: Home / Search screen.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _formError;

  Future<void> _pickLocation({required bool isOrigin}) async {
    final selected = await context.push<LocationOption>(
      AppRoutes.locationPicker,
    );
    if (selected == null || !mounted) return;
    final notifier = ref.read(searchFormProvider.notifier);
    if (isOrigin) {
      notifier.setOrigin(selected);
    } else {
      notifier.setDestination(selected);
    }
    setState(() => _formError = null);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = ref.read(searchFormProvider).date ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(today) ? today : current,
      firstDate: today,
      lastDate: today.add(const Duration(days: 180)),
    );
    if (picked != null && mounted) {
      ref.read(searchFormProvider.notifier).setDate(picked);
    }
  }

  void _searchBuses() {
    final l10n = context.l10n;
    final form = ref.read(searchFormProvider);

    if (form.origin == null) {
      setState(() => _formError = l10n.valSelectFrom);
      return;
    }
    if (form.destination == null) {
      setState(() => _formError = l10n.valSelectTo);
      return;
    }
    if (form.origin!.queryValue.trim().toLowerCase() ==
        form.destination!.queryValue.trim().toLowerCase()) {
      setState(() => _formError = l10n.valSameOriginDest);
      return;
    }

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() => _formError = null);
    context.push(
      AppRoutes.searchResults,
      extra: SearchTripsQuery(
        origin: form.origin!.queryValue,
        destination: form.destination!.queryValue,
        originLabel: form.origin!.displayName,
        destinationLabel: form.destination!.displayName,
        date: form.date,
        busType: form.busClass,
      ),
    );
  }

  Future<void> _refreshHome() async {
    await Future.wait([
      ref.read(popularRoutesProvider.notifier).refresh(),
      ref.read(activeLockProvider.notifier).refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final primary = theme.colorScheme.primary;

    final session = ref.watch(authSessionProvider);
    final form = ref.watch(searchFormProvider);
    final activeLockAsync = ref.watch(activeLockProvider);
    final popularAsync = ref.watch(popularRoutesProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.12),
                borderRadius: AppRadii.control,
              ),
              child: Icon(
                Icons.directions_bus_rounded,
                size: 20,
                color: primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              l10n.appName,
              style: theme.textTheme.titleLarge?.copyWith(
                color: primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          if (session.isAuthenticated)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: PopupMenuButton<String>(
                onSelected: (val) async {
                  if (val == 'profile') {
                    context.push(AppRoutes.profile);
                  } else if (val == 'logout') {
                    final confirm = await AppDialogs.showConfirmation(
                      context,
                      title: l10n.dialogLogoutTitle,
                      body: l10n.dialogLogoutBody,
                      confirmLabel: l10n.logOut,
                      isDestructive: true,
                    );
                    if (confirm && context.mounted) {
                      await ref.read(authSessionProvider.notifier).logout();
                      if (context.mounted) {
                        AppSnackbar.showSuccess(context, l10n.logoutSuccess);
                      }
                    }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'profile',
                    child: Text(session.user?.fullName ?? l10n.appName),
                  ),
                  PopupMenuItem(
                    value: 'logout',
                    child: Text(l10n.logOut),
                  ),
                ],
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: primary.withValues(alpha: 0.14),
                  child: Text(
                    session.user?.initials ?? 'U',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: TextButton(
                onPressed: () => context.push(AppRoutes.login),
                child: Text(l10n.logIn),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshHome,
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 28),
          children: [
            // 1. Active seat hold resume banner (authenticated users only)
            activeLockAsync.maybeWhen(
              data: (lock) => lock == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: ActiveLockResumeBanner(
                        lock: lock,
                        onExpired: () =>
                            ref.read(activeLockProvider.notifier).clear(),
                        onContinue: () => context.push(
                          AppRoutes.passengerDetails,
                          extra: lock,
                        ),
                      ),
                    ),
              orElse: () => const SizedBox.shrink(),
            ),

            // 2. Main Search Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // From & To with Swap button
                    Stack(
                      alignment: AlignmentDirectional.centerEnd,
                      children: [
                        Column(
                          children: [
                            _PickerFieldTile(
                              icon: Icons.trip_origin_rounded,
                              label: l10n.fromLabel,
                              value: form.origin?.displayName,
                              placeholder: l10n.selectOrigin,
                              onTap: () => _pickLocation(isOrigin: true),
                            ),
                            const SizedBox(height: 10),
                            _PickerFieldTile(
                              icon: Icons.location_on_outlined,
                              label: l10n.toLabel,
                              value: form.destination?.displayName,
                              placeholder: l10n.selectDestination,
                              onTap: () => _pickLocation(isOrigin: false),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 10),
                          child: Material(
                            color: theme.cardColor,
                            shape: CircleBorder(
                              side: BorderSide(color: safar.border),
                            ),
                            child: IconButton(
                              tooltip: l10n.swapLocations,
                              icon: Icon(
                                Icons.swap_vert_rounded,
                                color: primary,
                              ),
                              onPressed: () {
                                ref
                                    .read(searchFormProvider.notifier)
                                    .swapLocations();
                                setState(() => _formError = null);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Date (optional) + Bus Class (optional)
                    Row(
                      children: [
                        Expanded(
                          child: _PickerFieldTile(
                            icon: Icons.calendar_today_outlined,
                            label: l10n.dateLabel,
                            value: form.date != null
                                ? DateTimeUtils.formatShortDate(
                                    form.date!,
                                    locale: l10n.locale.languageCode,
                                  )
                                : null,
                            placeholder: l10n.anyDate,
                            onTap: _pickDate,
                            trailing: form.date != null
                                ? IconButton(
                                    icon: const Icon(Icons.close_rounded,
                                        size: 18),
                                    tooltip: l10n.clearDate,
                                    onPressed: () => ref
                                        .read(searchFormProvider.notifier)
                                        .setDate(null),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _PickerFieldTile(
                            icon: Icons.airline_seat_recline_normal_rounded,
                            label: l10n.busClassLabel,
                            value: form.busClass != null
                                ? l10n.busClassDisplay(form.busClass!.apiValue)
                                : null,
                            placeholder: l10n.busClassAny,
                            onTap: () async {
                              final picked = await showBusClassBottomSheet(
                                context,
                                current: form.busClass,
                              );
                              if (!mounted || picked == null) return;
                              ref
                                  .read(searchFormProvider.notifier)
                                  .setBusClass(picked.busClass);
                            },
                          ),
                        ),
                      ],
                    ),
                    if (_formError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _formError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: safar.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: l10n.searchBuses,
                      icon: Icons.search_rounded,
                      onPressed: _searchBuses,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // 3. Popular Routes Section
            popularAsync.when(
              loading: () => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.popularRoutes, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 120,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 3,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, _) =>
                          const SkeletonLoader(width: 210, height: 120),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.popularRoutes, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.couldntLoadPopularRoutes,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: safar.mutedForeground,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => ref
                                  .read(popularRoutesProvider.notifier)
                                  .refresh(),
                              child: Text(l10n.tryAgain),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              data: (routes) {
                if (routes.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.popularRoutes,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 140,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: routes.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: 12),
                          itemBuilder: (_, index) {
                            final route = routes[index];
                            return PopularRouteCard(
                              route: route,
                              onTap: () {
                                if (!ref.read(isOnlineProvider)) {
                                  AppSnackbar.showError(
                                    context,
                                    l10n.errorOffline,
                                  );
                                  return;
                                }
                                ref
                                    .read(searchFormProvider.notifier)
                                    .applyPopularRoute(route);
                                context.push(
                                  AppRoutes.searchResults,
                                  extra: SearchTripsQuery(
                                    origin: route.origin,
                                    destination: route.destination,
                                    originLabel: route.originLabel,
                                    destinationLabel: route.destinationLabel,
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // 4. Trust Highlights
            _TrustHighlightRow(
              icon: Icons.verified_user_outlined,
              title: l10n.trustVerifiedTitle,
              subtitle: l10n.trustVerifiedBody,
            ),
            const SizedBox(height: 10),
            _TrustHighlightRow(
              icon: Icons.lock_outline_rounded,
              title: l10n.trustPaymentsTitle,
              subtitle: l10n.trustPaymentsBody,
            ),
            const SizedBox(height: 10),
            _TrustHighlightRow(
              icon: Icons.currency_exchange_rounded,
              title: l10n.trustRefundsTitle,
              subtitle: l10n.trustRefundsBody,
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerFieldTile extends StatelessWidget {
  const _PickerFieldTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final hasValue = value != null && value!.trim().isNotEmpty;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.control,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
        decoration: BoxDecoration(
          color: safar.muted,
          borderRadius: AppRadii.control,
          border: Border.all(color: safar.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasValue ? value! : placeholder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: hasValue
                          ? theme.colorScheme.onSurface
                          : safar.mutedForeground,
                      fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class _TrustHighlightRow extends StatelessWidget {
  const _TrustHighlightRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final primary = theme.colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.1),
                borderRadius: AppRadii.control,
              ),
              child: Icon(icon, size: 22, color: primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
