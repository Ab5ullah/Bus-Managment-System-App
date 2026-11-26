import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/routes/domain/entities/route_summary.dart';
import 'package:bus_app/features/routes/presentation/providers/routes_provider.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';

class RouteStopsSheet extends ConsumerWidget {
  const RouteStopsSheet({
    super.key,
    required this.route,
  });

  final RouteSummary route;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(routeDetailProvider(route.id));
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final l10n = context.l10n;
    final primary = theme.colorScheme.primary;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: safar.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(route.name, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${route.code} · ${route.distanceKm.toStringAsFixed(0)} km',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: safar.mutedForeground,
                ),
              ),
              const SizedBox(height: 16),
              Text(l10n.routeStopsTitle, style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Expanded(
                child: detailAsync.when(
                  loading: () => ListView.separated(
                    controller: scrollController,
                    itemCount: 4,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, _) => const SkeletonLoader(height: 46),
                  ),
                  error: (err, _) => ErrorView(
                    message: err.toString().replaceFirst('Exception: ', ''),
                    onRetry: () => ref.invalidate(routeDetailProvider(route.id)),
                  ),
                  data: (detail) {
                    final canSearch = detail.originQuery.isNotEmpty &&
                        detail.destinationQuery.isNotEmpty &&
                        detail.originQuery != detail.destinationQuery;

                    return Column(
                      children: [
                        Expanded(
                          child: ListView.builder(
                            controller: scrollController,
                            itemCount: detail.stops.length,
                            itemBuilder: (context, index) {
                              final stop = detail.stops[index];
                              final isFirst = index == 0;
                              final isLast = index == detail.stops.length - 1;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Column(
                                      children: [
                                        Icon(
                                          isFirst || isLast
                                              ? Icons.radio_button_checked
                                              : Icons.circle_outlined,
                                          size: 18,
                                          color: primary,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            stop.terminalName.isEmpty
                                                ? stop.city
                                                : stop.terminalName,
                                            style: theme.textTheme.bodyLarge
                                                ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            '${stop.city} · ${stop.terminalCode}',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: safar.mutedForeground,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (stop.distanceFromOriginKm > 0)
                                      Text(
                                        '${stop.distanceFromOriginKm.toStringAsFixed(0)} km',
                                        style: AppTypography.mono(
                                          fontSize: 12,
                                          color: safar.mutedForeground,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        if (canSearch) ...[
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: l10n.searchTrips,
                            onPressed: () {
                              Navigator.of(context).pop();
                              context.push(
                                AppRoutes.searchResults,
                                extra: SearchTripsQuery(
                                  origin: detail.originQuery,
                                  destination: detail.destinationQuery,
                                  originLabel: detail.stops.first.city.isNotEmpty
                                      ? detail.stops.first.city
                                      : detail.originQuery,
                                  destinationLabel:
                                      detail.stops.last.city.isNotEmpty
                                          ? detail.stops.last.city
                                          : detail.destinationQuery,
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
