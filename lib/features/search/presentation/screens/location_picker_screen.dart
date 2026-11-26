import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/routes/domain/entities/terminal.dart';
import 'package:bus_app/features/routes/presentation/providers/routes_provider.dart';
import 'package:bus_app/features/search/domain/entities/search_enums.dart';
import 'package:bus_app/features/search/presentation/providers/search_provider.dart';

/// SCR-021: City / Terminal Location Picker.
class LocationPickerScreen extends ConsumerStatefulWidget {
  const LocationPickerScreen({super.key});

  @override
  ConsumerState<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _debouncedQuery = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: AppConstants.searchDebounceMs),
      () {
        if (!mounted) return;
        setState(() => _debouncedQuery = val.trim());
      },
    );
    setState(() {});
  }

  Future<void> _selectOption(LocationOption option) async {
    await ref
        .read(searchRepositoryProvider)
        .addRecentLocation(option.displayName);
    if (!mounted) return;
    context.pop(option);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final terminalsAsync = ref.watch(terminalsListProvider);
    final recentLocations =
        ref.read(searchRepositoryProvider).getRecentLocations();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.searchCityOrTerminal,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _debouncedQuery = '');
                      },
                    )
                  : null,
            ),
            onChanged: _onSearchChanged,
          ),
        ),
      ),
      body: terminalsAsync.when(
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 8,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, _) => const SkeletonLoader(height: 52),
        ),
        error: (err, _) => ErrorView(
          message: err.toString().replaceFirst('Exception: ', ''),
          onRetry: () => ref.read(terminalsListProvider.notifier).refresh(),
        ),
        data: (terminals) {
          final q = _debouncedQuery.toLowerCase();
          final filtered = q.isEmpty
              ? terminals
              : terminals
                  .where(
                    (t) =>
                        t.city.toLowerCase().contains(q) ||
                        t.name.toLowerCase().contains(q) ||
                        t.code.toLowerCase().contains(q),
                  )
                  .toList(growable: false);

          if (filtered.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '${l10n.noLocationsMatch} "$_debouncedQuery".',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: safar.mutedForeground,
                  ),
                ),
              ),
            );
          }

          final grouped = <String, List<Terminal>>{};
          for (final terminal in filtered) {
            final cityKey =
                terminal.city.isEmpty ? l10n.allCities : terminal.city;
            grouped.putIfAbsent(cityKey, () => []).add(terminal);
          }
          final sortedCities = grouped.keys.toList()..sort();

          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              if (q.isEmpty && recentLocations.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
                  child: Text(
                    l10n.recentSearches,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                ),
                ...recentLocations.map(
                  (recent) => ListTile(
                    leading: Icon(
                      Icons.history_rounded,
                      color: safar.mutedForeground,
                    ),
                    title: Text(recent),
                    onTap: () => _selectOption(
                      LocationOption(
                        displayName: recent,
                        queryValue: _extractQueryFromRecent(recent),
                      ),
                    ),
                  ),
                ),
                Divider(color: safar.border),
              ],
              ...sortedCities.expand((city) {
                final cityTerminals = grouped[city]!;
                return [
                  ListTile(
                    leading: Icon(
                      Icons.location_city_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      city,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    subtitle: Text(
                      l10n.selectCityTrips,
                      style: theme.textTheme.bodySmall,
                    ),
                    onTap: () => _selectOption(
                      LocationOption(
                        displayName: city,
                        queryValue: city,
                        city: city,
                      ),
                    ),
                  ),
                  ...cityTerminals.map(
                    (t) => ListTile(
                      contentPadding:
                          const EdgeInsetsDirectional.fromSTEB(32, 0, 16, 0),
                      leading: Icon(
                        Icons.directions_bus_outlined,
                        size: 20,
                        color: safar.mutedForeground,
                      ),
                      title: Text('${t.name} · ${t.code}'),
                      subtitle: t.address.isNotEmpty
                          ? Text(
                              t.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      onTap: () => _selectOption(
                        LocationOption(
                          displayName: '${t.name} · ${t.code}',
                          queryValue: t.code.isNotEmpty ? t.code : t.name,
                          city: t.city,
                          terminalCode: t.code,
                        ),
                      ),
                    ),
                  ),
                ];
              }),
            ],
          );
        },
      ),
    );
  }

  static String _extractQueryFromRecent(String recent) {
    final parts = recent.split('·');
    if (parts.length == 2 && parts.last.trim().isNotEmpty) {
      return parts.last.trim();
    }
    return recent;
  }
}
