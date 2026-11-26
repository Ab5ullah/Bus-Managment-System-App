import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/search/domain/entities/search_enums.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/presentation/providers/search_provider.dart';
import 'package:bus_app/features/search/presentation/widgets/filters_bottom_sheet.dart';
import 'package:bus_app/features/search/presentation/widgets/trip_card.dart';

/// SCR-022: Paginated & filterable Trip Search Results screen.
class SearchResultsScreen extends ConsumerStatefulWidget {
  const SearchResultsScreen({super.key, required this.initialQuery});

  final SearchTripsQuery initialQuery;

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(tripSearchControllerProvider.notifier)
            .load(widget.initialQuery);
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 220) {
      ref.read(tripSearchControllerProvider.notifier).loadNextPage();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _openFilters(SearchTripsQuery current) async {
    final updated = await showFiltersBottomSheet(
      context,
      currentQuery: current,
    );
    if (updated != null && mounted) {
      await ref.read(tripSearchControllerProvider.notifier).load(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final primary = theme.colorScheme.primary;
    final state = ref.watch(tripSearchControllerProvider);
    final query = state.query.origin.isEmpty
        ? widget.initialQuery
        : state.query;

    final subtitle = query.date != null
        ? DateTimeUtils.formatShortDate(
            query.date!,
            locale: l10n.locale.languageCode,
          )
        : l10n.anyDate;

    return Scaffold(
      appBar: SafarAppBar(
        title: '${query.displayOrigin} → ${query.displayDestination}',
        subtitle: subtitle,
        actions: [
          IconButton(
            tooltip: l10n.filtersTitle,
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _openFilters(query),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Filter bar
          Container(
            height: 52,
            decoration: BoxDecoration(
              color: theme.cardColor,
              border: Border(bottom: BorderSide(color: safar.border)),
            ),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                _FilterPill(
                  label: _sortChipLabel(query.sortBy, l10n),
                  active: query.sortBy != TripSortBy.departureAsc,
                  primary: primary,
                  onTap: () => _openFilters(query),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: query.busType != null
                      ? l10n.busClassDisplay(query.busType!.apiValue)
                      : l10n.busTypeChip,
                  active: query.busType != null,
                  primary: primary,
                  onTap: () => _openFilters(query),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: query.departureWindow != null
                      ? _windowChipLabel(query.departureWindow!, l10n)
                      : l10n.departureChip,
                  active: query.departureWindow != null,
                  primary: primary,
                  onTap: () => _openFilters(query),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: query.maxPrice != null
                      ? '≤ ${CurrencyFormatter.formatPkr(query.maxPrice)}'
                      : l10n.maxPriceChip,
                  active: query.maxPrice != null,
                  primary: primary,
                  onTap: () => _openFilters(query),
                ),
                if (query.hasActiveFilters) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => ref
                        .read(tripSearchControllerProvider.notifier)
                        .load(query.resetFilters()),
                    child: Text(l10n.clearAll),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _buildBody(context, l10n, theme, safar, state, query),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    SafarThemeExtension safar,
    TripSearchResultsState state,
    SearchTripsQuery query,
  ) {
    if (state.isLoadingInitial || state.query.origin.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const SkeletonLoader(height: 164),
      );
    }

    if (state.errorMessage != null && state.trips.isEmpty) {
      return ErrorView(
        message: state.errorMessage!,
        onRetry: () =>
            ref.read(tripSearchControllerProvider.notifier).refresh(),
      );
    }

    if (state.trips.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.directions_bus_outlined,
                  size: 52,
                  color: safar.mutedForeground,
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.noBusesFoundTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.noBusesFoundBody,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: safar.mutedForeground,
                  ),
                ),
                const SizedBox(height: 20),
                if (query.hasActiveFilters) ...[
                  PrimaryButton(
                    label: l10n.clearFilters,
                    onPressed: () => ref
                        .read(tripSearchControllerProvider.notifier)
                        .load(query.resetFilters()),
                  ),
                  const SizedBox(height: 10),
                ],
                OutlinedButton(
                  onPressed: () => context.pop(),
                  child: Text(l10n.changeSearch),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final countText = state.totalResults == 1
        ? l10n.tripsFoundSingle
        : '${state.totalResults} ${l10n.tripsFoundPlural}';

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(tripSearchControllerProvider.notifier).refresh(),
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: state.trips.length + 1 + (state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, index) => SizedBox(height: index == 0 ? 10 : 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Text(
              countText,
              style: theme.textTheme.labelMedium?.copyWith(
                color: safar.mutedForeground,
              ),
            );
          }

          final tripIndex = index - 1;
          if (tripIndex >= state.trips.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final trip = state.trips[tripIndex];
          return TripCard(
            trip: trip,
            onSelectSeats: () =>
                context.push(AppRoutes.seatSelection, extra: trip),
          );
        },
      ),
    );
  }

  String _sortChipLabel(TripSortBy sortBy, AppLocalizations l10n) {
    return switch (sortBy) {
      TripSortBy.departureAsc => l10n.sortBy,
      TripSortBy.departureDesc => l10n.sortLatest,
      TripSortBy.priceAsc => l10n.sortLowestPrice,
      TripSortBy.priceDesc => l10n.sortHighestPrice,
      TripSortBy.durationAsc => l10n.sortShortestDuration,
    };
  }

  String _windowChipLabel(DepartureWindow w, AppLocalizations l10n) {
    return switch (w) {
      DepartureWindow.morning => l10n.depMorning,
      DepartureWindow.afternoon => l10n.depAfternoon,
      DepartureWindow.night => l10n.depNight,
    };
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.active,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: active,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: primary,
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: active
            ? Theme.of(context).colorScheme.onPrimary
            : Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}
