import 'package:flutter/material.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/features/search/domain/entities/search_enums.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';

/// SCR-023: Filters & Sort bottom sheet.
Future<SearchTripsQuery?> showFiltersBottomSheet(
  BuildContext context, {
  required SearchTripsQuery currentQuery,
}) {
  return showModalBottomSheet<SearchTripsQuery>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _FiltersBottomSheetBody(initial: currentQuery),
  );
}

class _FiltersBottomSheetBody extends StatefulWidget {
  const _FiltersBottomSheetBody({required this.initial});

  final SearchTripsQuery initial;

  @override
  State<_FiltersBottomSheetBody> createState() =>
      _FiltersBottomSheetBodyState();
}

class _FiltersBottomSheetBodyState extends State<_FiltersBottomSheetBody> {
  static const double _maxSliderLimit = 15000;

  late TripSortBy _sortBy;
  BusClass? _busType;
  DepartureWindow? _departureWindow;
  double? _maxPrice;

  @override
  void initState() {
    super.initState();
    _sortBy = widget.initial.sortBy;
    _busType = widget.initial.busType;
    _departureWindow = widget.initial.departureWindow;
    _maxPrice = widget.initial.maxPrice;
  }

  void _reset() {
    setState(() {
      _sortBy = TripSortBy.departureAsc;
      _busType = null;
      _departureWindow = null;
      _maxPrice = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final primary = theme.colorScheme.primary;

    final sortOptions = <(TripSortBy, String)>[
      (TripSortBy.departureAsc, l10n.sortEarliest),
      (TripSortBy.departureDesc, l10n.sortLatest),
      (TripSortBy.priceAsc, l10n.sortLowestPrice),
      (TripSortBy.priceDesc, l10n.sortHighestPrice),
      (TripSortBy.durationAsc, l10n.sortShortestDuration),
    ];

    final busOptions = <(BusClass, String)>[
      (BusClass.standardAc, l10n.busClassStandardAc),
      (BusClass.executive, l10n.busClassExecutive),
      (BusClass.luxury, l10n.busClassLuxury),
      (BusClass.sleeper, l10n.busClassSleeper),
    ];

    final windowOptions = <(DepartureWindow, String)>[
      (DepartureWindow.morning, l10n.depMorning),
      (DepartureWindow.afternoon, l10n.depAfternoon),
      (DepartureWindow.night, l10n.depNight),
    ];

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.filtersTitle,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: _reset,
                      child: Text(l10n.reset),
                    ),
                  ],
                ),
              ),
              Divider(color: safar.border),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(l10n.sortBy, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    RadioGroup<TripSortBy>(
                      groupValue: _sortBy,
                      onChanged: (val) {
                        if (val != null) setState(() => _sortBy = val);
                      },
                      child: Column(
                        children: sortOptions
                            .map(
                              (opt) => RadioListTile<TripSortBy>(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                value: opt.$1,
                                title: Text(opt.$2),
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(l10n.busTypeChip, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: busOptions.map((opt) {
                        final selected = _busType == opt.$1;
                        return ChoiceChip(
                          label: Text(opt.$2),
                          selected: selected,
                          onSelected: (_) => setState(
                            () => _busType = selected ? null : opt.$1,
                          ),
                        );
                      }).toList(growable: false),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.departureTimeTitle,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: windowOptions.map((opt) {
                        final selected = _departureWindow == opt.$1;
                        return ChoiceChip(
                          label: Text(opt.$2),
                          selected: selected,
                          onSelected: (_) => setState(
                            () => _departureWindow = selected ? null : opt.$1,
                          ),
                        );
                      }).toList(growable: false),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.maxPriceChip,
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          _maxPrice == null
                              ? l10n.anyPrice
                              : CurrencyFormatter.formatPkr(_maxPrice),
                          style: AppTypography.mono(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _maxPrice ?? _maxSliderLimit,
                      min: 500,
                      max: _maxSliderLimit,
                      divisions: 29,
                      onChanged: (value) {
                        setState(() {
                          _maxPrice = value >= _maxSliderLimit ? null : value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              Divider(color: safar.border),
              Padding(
                padding: const EdgeInsets.all(16),
                child: PrimaryButton(
                  label: l10n.apply,
                  onPressed: () {
                    final next = widget.initial.copyWith(
                      sortBy: _sortBy,
                      busType: _busType,
                      clearBusType: _busType == null,
                      departureWindow: _departureWindow,
                      clearDepartureWindow: _departureWindow == null,
                      maxPrice: _maxPrice,
                      clearMaxPrice: _maxPrice == null,
                      page: 1,
                    );
                    Navigator.of(context).pop(next);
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
