import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/routes/presentation/providers/routes_provider.dart';
import 'package:bus_app/features/routes/presentation/widgets/route_card.dart';
import 'package:bus_app/features/routes/presentation/widgets/route_stops_sheet.dart';
import 'package:bus_app/features/routes/presentation/widgets/terminal_card.dart';

/// SCR-060 (Routes) & SCR-061 (Terminals) tabbed directory screen.
class RoutesScreen extends ConsumerStatefulWidget {
  const RoutesScreen({super.key});

  @override
  ConsumerState<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends ConsumerState<RoutesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _terminalSearchController = TextEditingController();
  String _selectedCity = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _terminalSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Scaffold(
      appBar: SafarAppBar(
        title: l10n.navRoutes,
        showBack: false,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: theme.colorScheme.primary,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: safar.mutedForeground,
          tabs: [
            Tab(text: l10n.routesTab),
            Tab(text: l10n.terminalsTab),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRoutesTab(context, l10n),
          _buildTerminalsTab(context, l10n, safar),
        ],
      ),
    );
  }

  Widget _buildRoutesTab(BuildContext context, AppLocalizations l10n) {
    final routesAsync = ref.watch(routesListProvider);
    return routesAsync.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const SkeletonLoader(height: 78),
      ),
      error: (err, _) => ErrorView(
        message: err.toString().replaceFirst('Exception: ', ''),
        onRetry: () => ref.read(routesListProvider.notifier).refresh(),
      ),
      data: (routes) {
        if (routes.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => ref.read(routesListProvider.notifier).refresh(),
            child: ListView(
              children: [
                const SizedBox(height: 120),
                Center(child: Text(l10n.noRoutesAvailable)),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.read(routesListProvider.notifier).refresh(),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: routes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final route = routes[index];
              return RouteCard(
                route: route,
                onTap: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => RouteStopsSheet(route: route),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTerminalsTab(
    BuildContext context,
    AppLocalizations l10n,
    SafarThemeExtension safar,
  ) {
    final terminalsAsync = ref.watch(terminalsListProvider);
    return terminalsAsync.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, _) => const SkeletonLoader(height: 92),
      ),
      error: (err, _) => ErrorView(
        message: err.toString().replaceFirst('Exception: ', ''),
        onRetry: () => ref.read(terminalsListProvider.notifier).refresh(),
      ),
      data: (terminals) {
        final cities = terminals
            .map((t) => t.city)
            .where((c) => c.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
        final query = _terminalSearchController.text.trim().toLowerCase();
        final filtered = terminals.where((t) {
          if (_selectedCity.isNotEmpty && t.city != _selectedCity) {
            return false;
          }
          if (query.isEmpty) return true;
          return t.name.toLowerCase().contains(query) ||
              t.code.toLowerCase().contains(query) ||
              t.city.toLowerCase().contains(query) ||
              t.address.toLowerCase().contains(query);
        }).toList(growable: false);

        return Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 8),
              child: TextField(
                controller: _terminalSearchController,
                decoration: InputDecoration(
                  hintText: l10n.searchTerminalsHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _terminalSearchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _terminalSearchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (cities.isNotEmpty)
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(l10n.allCities),
                        selected: _selectedCity.isEmpty,
                        onSelected: (_) => setState(() => _selectedCity = ''),
                      ),
                    ),
                    ...cities.map(
                      (city) => Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(city),
                          selected: _selectedCity == city,
                          onSelected: (_) => setState(
                            () => _selectedCity =
                                _selectedCity == city ? '' : city,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        l10n.noTerminalsAvailable,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: safar.mutedForeground,
                            ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () =>
                          ref.read(terminalsListProvider.notifier).refresh(),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, index) =>
                            TerminalCard(terminal: filtered[index]),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}
