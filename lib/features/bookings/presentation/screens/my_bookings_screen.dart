import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/server_clock.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/core/widgets/status_badge.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';
import 'package:bus_app/features/bookings/presentation/providers/bookings_provider.dart';

/// SCR-040: My Bookings — guest login prompt (`CD-02`) or customer booking list
/// with All / Upcoming / Past / Pending / Cancelled filter tabs, pull-to-refresh,
/// infinite pagination, offline cache banner, and PNR search shortcut (`SCR-046`).
class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _tabs = BookingListTab.values;

  @override
  void initState() {
    super.initState();
    final initialIndex = _tabs.indexOf(ref.read(myBookingsProvider).activeTab);
    _tabController = TabController(
      length: _tabs.length,
      vsync: this,
      initialIndex: initialIndex >= 0 ? initialIndex : 0,
    )..addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    final selected = _tabs[_tabController.index];
    if (ref.read(myBookingsProvider).activeTab != selected) {
      ref.read(myBookingsProvider.notifier).setTab(selected);
    }
  }

  String _tabLabel(BookingListTab tab, AppLocalizations l10n) {
    return switch (tab) {
      BookingListTab.all => l10n.tabAll,
      BookingListTab.upcoming => l10n.tabUpcoming,
      BookingListTab.past => l10n.tabPast,
      BookingListTab.pending => l10n.tabPending,
      BookingListTab.cancelled => l10n.tabCancelled,
    };
  }

  String _emptyMessageForTab(BookingListTab tab, AppLocalizations l10n) {
    return switch (tab) {
      BookingListTab.all => l10n.noBookingsYetBody,
      BookingListTab.upcoming => l10n.noUpcomingBookings,
      BookingListTab.past => l10n.noPastBookings,
      BookingListTab.pending => l10n.noPendingBookings,
      BookingListTab.cancelled => l10n.noCancelledBookings,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = ref.watch(authSessionProvider);

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: SafarAppBar(
          title: l10n.navMyBookings,
          showBack: false,
        ),
        body: _GuestBookingsPrompt(
          onLogin: () => context.push(
            AppRoutes.login,
            extra: const LoginRouteArgs(returnTo: AppRoutes.myBookings),
          ),
          onRegister: () => context.push(
            AppRoutes.register,
            extra: const RegisterRouteArgs(returnTo: AppRoutes.myBookings),
          ),
        ),
      );
    }

    final state = ref.watch(myBookingsProvider);
    final safar = context.safarColors;
    final theme = Theme.of(context);
    final nowUtc = ref.read(serverClockProvider).nowUtc();
    final filtered = state.filteredBookings(nowUtc);

    return Scaffold(
      appBar: SafarAppBar(
        title: l10n.navMyBookings,
        showBack: false,
        actions: [
          IconButton(
            onPressed: () => context.push(AppRoutes.pnrLookup),
            icon: const Icon(Icons.search_rounded),
            tooltip: l10n.findBookingTitle,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: _tabs
              .map((t) => Tab(text: _tabLabel(t, l10n)))
              .toList(growable: false),
        ),
      ),
      body: Column(
        children: [
          if (state.isShowingCached)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: safar.secondarySurface,
              child: Row(
                children: [
                  Icon(
                    Icons.offline_pin_outlined,
                    size: 16,
                    color: safar.mutedForeground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.showingOfflineCached,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: safar.mutedForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _buildListBody(
              context,
              l10n: l10n,
              state: state,
              filtered: filtered,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListBody(
    BuildContext context, {
    required AppLocalizations l10n,
    required MyBookingsState state,
    required List<BookingSummary> filtered,
  }) {
    if (state.isLoadingInitial && state.bookings.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const SkeletonLoader(height: 128),
      );
    }

    if (state.errorMessage != null && state.bookings.isEmpty) {
      return ErrorView(
        message: state.errorMessage ?? l10n.couldntLoadBookings,
        onRetry: () =>
            ref.read(myBookingsProvider.notifier).loadInitial(l10n: l10n),
      );
    }

    if (filtered.isEmpty) {
      return RefreshIndicator(
        onRefresh: () =>
            ref.read(myBookingsProvider.notifier).refresh(l10n: l10n),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 48),
            _EmptyBookingsCard(
              title: state.activeTab == BookingListTab.all
                  ? l10n.noBookingsYetTitle
                  : _emptyMessageForTab(state.activeTab, l10n),
              subtitle: state.activeTab == BookingListTab.all
                  ? l10n.noBookingsYetBody
                  : null,
              onSearchBuses: () => context.go(AppRoutes.home),
            ),
          ],
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.pixels >=
            notification.metrics.maxScrollExtent - 160) {
          ref.read(myBookingsProvider.notifier).loadNextPage();
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () =>
            ref.read(myBookingsProvider.notifier).refresh(l10n: l10n),
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: filtered.length + (state.isLoadingMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index >= filtered.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
              );
            }
            final booking = filtered[index];
            return _BookingSummaryCard(
              booking: booking,
              onTap: () => context.push(
                AppRoutes.bookingDetailPath(booking.pnr),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GuestBookingsPrompt extends StatelessWidget {
  const _GuestBookingsPrompt({
    required this.onLogin,
    required this.onRegister,
  });

  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.confirmation_number_outlined,
                      size: 36,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.guestBookingsTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.guestBookingsBody,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 20),
                  PrimaryButton(
                    label: l10n.logIn,
                    onPressed: onLogin,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: onRegister,
                      child: Text(l10n.createAccount),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyBookingsCard extends StatelessWidget {
  const _EmptyBookingsCard({
    required this.title,
    this.subtitle,
    required this.onSearchBuses,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onSearchBuses;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.directions_bus_outlined,
              size: 42,
              color: safar.mutedForeground,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: safar.mutedForeground,
                ),
              ),
            ],
            const SizedBox(height: 18),
            PrimaryButton(
              label: l10n.searchBuses,
              onPressed: onSearchBuses,
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingSummaryCard extends StatelessWidget {
  const _BookingSummaryCard({
    required this.booking,
    required this.onTap,
  });

  final BookingSummary booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: safar.secondarySurface,
                      borderRadius: AppRadii.control,
                      border: Border.all(color: safar.border),
                    ),
                    child: Text(
                      booking.pnr,
                      style: AppTypography.mono(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const Spacer(),
                  StatusBadge(status: booking.status),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                booking.displayRoute,
                style: theme.textTheme.titleMedium,
              ),
              if (booking.departureTimeUtc != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 15,
                      color: safar.mutedForeground,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateTimeUtils.formatDateTime(
                        booking.departureTimeUtc!,
                        locale: l10n.locale.languageCode,
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: safar.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Divider(height: 1, color: safar.border),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.seatNumbers.isNotEmpty
                          ? '${l10n.seatLabel}: ${booking.seatNumbers.join(', ')}'
                          : booking.originTerminal,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: safar.mutedForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    CurrencyFormatter.formatPkr(
                      booking.netAmount,
                      currency: booking.currency,
                    ),
                    style: AppTypography.mono(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
