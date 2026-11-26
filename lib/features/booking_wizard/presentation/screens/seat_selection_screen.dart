import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';
import 'package:bus_app/features/booking_wizard/presentation/providers/booking_wizard_provider.dart';
import 'package:bus_app/features/booking_wizard/presentation/widgets/coach_seat_map.dart';
import 'package:bus_app/features/booking_wizard/presentation/widgets/selected_seats_sheet.dart';
import 'package:bus_app/features/bootstrap/presentation/providers/bootstrap_provider.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/presentation/providers/search_provider.dart';

/// SCR-030: Seat Selection screen (Step 1 of 3).
///
/// Guests may browse and select seats; tapping `Hold Seats` triggers the
/// login gate (`CD-02`, `CD-04`) and restores selection on return.
class SeatSelectionScreen extends ConsumerStatefulWidget {
  const SeatSelectionScreen({
    super.key,
    this.trip,
  });

  final TripSummary? trip;

  @override
  ConsumerState<SeatSelectionScreen> createState() =>
      _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends ConsumerState<SeatSelectionScreen> {
  SeatMapData? _seatMap;
  bool _isLoading = true;
  bool _isLocking = false;
  String? _errorMessage;
  int _activeDeck = 1;
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.trip != null) {
        ref.read(bookingWizardProvider.notifier).startForTrip(widget.trip!);
      }
      _loadSeatMap();
      _autoRefreshTimer = Timer.periodic(
        const Duration(seconds: AppConstants.seatMapAutoRefreshSeconds),
        (_) => _loadSeatMap(silent: true),
      );
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  TripSummary? get _effectiveTrip =>
      widget.trip ?? ref.read(bookingWizardProvider).trip;

  Future<void> _loadSeatMap({bool silent = false}) async {
    final trip = _effectiveTrip;
    if (trip == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = context.l10n.seatMapUnavailable;
        });
      }
      return;
    }

    if (!silent && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    final res = await ref.read(getSeatMapUseCaseProvider).call(
          tripId: trip.tripId,
          fromStopId: trip.fromStopId,
          toStopId: trip.toStopId,
        );

    if (!mounted) return;
    res.when(
      success: (map) {
        setState(() {
          _seatMap = map;
          _isLoading = false;
          _errorMessage = null;
          if (!map.decks.contains(_activeDeck) && map.decks.isNotEmpty) {
            _activeDeck = map.decks.first;
          }
        });
        _reconcileSelectionWithMap(map);
      },
      failure: (failure) {
        if (!silent) {
          setState(() {
            _isLoading = false;
            _errorMessage = ErrorMessageMapper.resolve(failure, context.l10n);
          });
        }
      },
    );
  }

  void _reconcileSelectionWithMap(SeatMapData map) {
    final wizard = ref.read(bookingWizardProvider);
    if (wizard.selectedSeatIds.isEmpty) return;

    final byId = {for (final s in map.seats) s.id: s};
    final validIds = <String>[];
    final validGenders = <String, String>{};
    var removedAny = false;

    for (final id in wizard.selectedSeatIds) {
      final seat = byId[id];
      final gender = wizard.seatGenders[id] ?? wizard.activeGender;
      if (seat != null && seat.isSelectableFor(gender)) {
        validIds.add(id);
        validGenders[id] = seat.isFemaleRestricted ? 'FEMALE' : gender;
      } else {
        removedAny = true;
      }
    }

    if (removedAny) {
      ref.read(bookingWizardProvider.notifier).setSelection(
            selectedSeatIds: validIds,
            seatGenders: validGenders,
          );
      AppSnackbar.showInfo(context, context.l10n.errorSeatTaken);
    }
  }

  void _onGenderChanged(String newGender) {
    final l10n = context.l10n;
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    final notifier = ref.read(bookingWizardProvider.notifier);
    notifier.setActiveGender(newGender);

    final map = _seatMap;
    final wizard = ref.read(bookingWizardProvider);
    if (map == null || wizard.selectedSeatIds.isEmpty) return;

    final byId = {for (final s in map.seats) s.id: s};
    final keptIds = <String>[];
    final keptGenders = <String, String>{};
    var removedCount = 0;

    for (final id in wizard.selectedSeatIds) {
      final seat = byId[id];
      if (seat != null && seat.isSelectableFor(newGender)) {
        keptIds.add(id);
        keptGenders[id] = seat.isFemaleRestricted ? 'FEMALE' : newGender;
      } else {
        removedCount++;
      }
    }

    notifier.setSelection(selectedSeatIds: keptIds, seatGenders: keptGenders);
    if (removedCount > 0) {
      AppSnackbar.showInfo(context, l10n.seatsRemovedGender);
    }
  }

  void _toggleSeat(SeatItem seat) {
    final l10n = context.l10n;
    final config = ref.read(appConfigProvider);
    final wizard = ref.read(bookingWizardProvider);
    final notifier = ref.read(bookingWizardProvider.notifier);

    final ids = List<String>.from(wizard.selectedSeatIds);
    final genders = Map<String, String>.from(wizard.seatGenders);

    if (ids.contains(seat.id)) {
      ids.remove(seat.id);
      genders.remove(seat.id);
    } else {
      if (ids.length >= config.maxSeatsPerBooking) {
        AppSnackbar.showInfo(
          context,
          '${l10n.maxSeatsReached} ${config.maxSeatsPerBooking} ${l10n.seatsSuffix}',
        );
        return;
      }
      ids.add(seat.id);
      genders[seat.id] =
          seat.isFemaleRestricted ? 'FEMALE' : wizard.activeGender;
    }

    notifier.setSelection(selectedSeatIds: ids, seatGenders: genders);
  }

  Future<void> _holdSeats() async {
    final l10n = context.l10n;
    final wizard = ref.read(bookingWizardProvider);
    if (wizard.selectedSeatIds.isEmpty || _isLocking) return;

    // CD-02 / CD-04: Guests must log in before holding seats.
    if (!ref.read(authSessionProvider).isAuthenticated) {
      context.push(
        AppRoutes.login,
        extra: const LoginRouteArgs(
          returnTo: AppRoutes.seatSelection,
          fromSeatSelection: true,
        ),
      );
      return;
    }

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    final trip = _effectiveTrip;
    final map = _seatMap;
    if (trip == null || map == null) return;

    final seatById = {for (final s in map.seats) s.id: s};
    final selectedDetails = wizard.selectedSeatIds
        .map((id) => seatById[id])
        .whereType<SeatItem>()
        .toList(growable: false);

    final config = ref.read(appConfigProvider);
    setState(() => _isLocking = true);

    final result = await ref.read(lockSeatsUseCaseProvider).call(
          tripId: trip.tripId,
          fromStopId: trip.fromStopId,
          toStopId: trip.toStopId,
          seatIds: wizard.selectedSeatIds,
          seatGenders: wizard.seatGenders,
          lockDurationMinutes: config.seatLockDurationMinutes,
          selectedSeatDetails: selectedDetails,
          routeLabel: '${trip.originCity} → ${trip.destinationCity}',
        );

    if (!mounted) return;
    setState(() => _isLocking = false);

    result.when(
      success: (lock) {
        ref.read(bookingWizardProvider.notifier).setSeatLock(lock);
        ref.read(activeLockProvider.notifier).refresh();
        AppSnackbar.showSuccess(
          context,
          '${l10n.seatsHeldMinutes} ${config.seatLockDurationMinutes} ${l10n.minutesSuffix}',
        );
        context.push(AppRoutes.passengerDetails);
      },
      failure: (failure) {
        if (failure is ConflictFailure) {
          AppSnackbar.showError(context, l10n.errorSeatTaken);
          _loadSeatMap();
        } else {
          AppSnackbar.showError(
            context,
            ErrorMessageMapper.resolve(failure, l10n),
          );
        }
      },
    );
  }

  Future<void> _handleBack() async {
    final l10n = context.l10n;
    final lock = ref.read(bookingWizardProvider).seatLock;
    if (lock == null) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
      return;
    }

    // D-04: Confirm releasing active seat lock.
    final release = await AppDialogs.showConfirmation(
      context,
      title: l10n.dialogReleaseSeatsTitle,
      body: l10n.dialogReleaseSeatsBody,
      confirmLabel: l10n.dialogRelease,
      cancelLabel: l10n.dialogKeepSeats,
      isDestructive: true,
    );

    if (!release || !mounted) return;
    await ref.read(unlockSeatsUseCaseProvider).call(lock.lockToken);
    ref.read(bookingWizardProvider.notifier).clearSeatLockOnly();
    ref.read(activeLockProvider.notifier).clear();
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final config = ref.watch(appConfigProvider);
    final wizard = ref.watch(bookingWizardProvider);
    final trip = widget.trip ?? wizard.trip;

    final subtitle = trip != null
        ? '${trip.originCity} → ${trip.destinationCity} · ${DateTimeUtils.formatTime24(trip.departureTimeUtc)} · ${l10n.step1Of3}'
        : l10n.step1Of3;

    final map = _seatMap;
    final seatById =
        map == null ? <String, SeatItem>{} : {for (final s in map.seats) s.id: s};
    final selectedSeats = wizard.selectedSeatIds
        .map((id) => seatById[id])
        .whereType<SeatItem>()
        .toList(growable: false);

    final totalFare = selectedSeats.fold<double>(0, (s, item) => s + item.fare);
    final selectedNumbers =
        selectedSeats.map((s) => s.seatNumber).join(', ');

    return PopScope(
      canPop: wizard.seatLock == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: SafarAppBar(
          title: l10n.selectSeatsTitle,
          subtitle: subtitle,
          onBackPressed: _handleBack,
        ),
        body: _isLoading
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: List.generate(
                    6,
                    (_) => const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: SkeletonLoader(height: 54),
                    ),
                  ),
                ),
              )
            : _errorMessage != null
                ? ErrorView(
                    message: _errorMessage!,
                    onRetry: _loadSeatMap,
                  )
                : map == null || map.seats.isEmpty
                    ? ErrorView(
                        message: l10n.seatMapUnavailable,
                        onRetry: _loadSeatMap,
                      )
                    : RefreshIndicator(
                        onRefresh: () => _loadSeatMap(),
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Text(
                              l10n.selectingSeatsFor,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: safar.mutedForeground,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SegmentedButton<String>(
                              showSelectedIcon: false,
                              segments: [
                                ButtonSegment(
                                  value: 'MALE',
                                  label: Text(l10n.genderMale),
                                ),
                                ButtonSegment(
                                  value: 'FEMALE',
                                  label: Text(l10n.genderFemale),
                                ),
                                ButtonSegment(
                                  value: 'OTHER',
                                  label: Text(l10n.genderOther),
                                ),
                              ],
                              selected: {wizard.activeGender},
                              onSelectionChanged: (sel) =>
                                  _onGenderChanged(sel.first),
                            ),
                            if (map.decks.length > 1) ...[
                              const SizedBox(height: 14),
                              SegmentedButton<int>(
                                showSelectedIcon: false,
                                segments: map.decks
                                    .map(
                                      (d) => ButtonSegment(
                                        value: d,
                                        label: Text(
                                          d == 1
                                              ? l10n.lowerDeck
                                              : l10n.upperDeck,
                                        ),
                                      ),
                                    )
                                    .toList(growable: false),
                                selected: {_activeDeck},
                                onSelectionChanged: (sel) => setState(
                                  () => _activeDeck = sel.first,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            CoachSeatMap(
                              seats: map.seats,
                              activeDeck: _activeDeck,
                              activeGender: wizard.activeGender,
                              selectedSeatIds:
                                  wizard.selectedSeatIds.toSet(),
                              onSeatTap: _toggleSeat,
                              onFemaleRestrictedTap: () =>
                                  AppSnackbar.showInfo(
                                context,
                                l10n.femaleAdjacentTooltip,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _SeatLegend(safar: safar, l10n: l10n),
                          ],
                        ),
                      ),
        bottomNavigationBar: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            border: Border(top: BorderSide(color: safar.border)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selectedSeats.isNotEmpty) ...[
                  InkWell(
                    onTap: () {
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => SelectedSeatsSheet(
                          selectedSeats: selectedSeats,
                          seatGenders: wizard.seatGenders,
                          currency: map?.currency ?? 'PKR',
                          onGenderChanged: (seatId, newGender) {
                            final updated = Map<String, String>.from(
                              ref.read(bookingWizardProvider).seatGenders,
                            )..[seatId] = newGender;
                            ref
                                .read(bookingWizardProvider.notifier)
                                .setSelection(
                                  selectedSeatIds:
                                      ref
                                          .read(bookingWizardProvider)
                                          .selectedSeatIds,
                                  seatGenders: updated,
                                );
                          },
                          onRemoveSeat: (seatId) {
                            final s = seatById[seatId];
                            if (s != null) _toggleSeat(s);
                          },
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      selectedSeats.length == 1
                                          ? l10n.seatSelectedSingle
                                          : '${selectedSeats.length} ${l10n.seatsSelectedPlural}',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.keyboard_arrow_up_rounded,
                                      size: 18,
                                    ),
                                  ],
                                ),
                                Text(
                                  selectedNumbers,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.mono(
                                    fontSize: 12,
                                    color: safar.mutedForeground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatPkr(
                              totalFare,
                              currency: map?.currency ?? 'PKR',
                            ),
                            style: AppTypography.mono(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                PrimaryButton(
                  label:
                      '${l10n.holdSeats} (${config.seatLockDurationMinutes} ${l10n.minUnit})',
                  isLoading: _isLocking,
                  onPressed: selectedSeats.isEmpty ? null : _holdSeats,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SeatLegend extends StatelessWidget {
  const _SeatLegend({
    required this.safar,
    required this.l10n,
  });

  final SafarThemeExtension safar;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      children: [
        _LegendChip(
          fill: safar.seatAvailableFill,
          border: safar.seatAvailableBorder,
          label: l10n.seatAvailable,
        ),
        _LegendChip(
          fill: safar.seatSelectedFill,
          border: safar.seatSelectedBorder,
          label: l10n.seatSelected,
        ),
        _LegendChip(
          fill: safar.ladiesFill,
          border: safar.ladiesBorder,
          label: l10n.seatFemaleOnly,
        ),
        _LegendChip(
          fill: safar.muted,
          border: safar.border,
          label: l10n.seatBooked,
        ),
        _LegendChip(
          fill: safar.muted,
          border: safar.border,
          label: l10n.seatBlocked,
          hasBlockIcon: true,
        ),
      ],
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.fill,
    required this.border,
    required this.label,
    this.hasBlockIcon = false,
  });

  final Color fill;
  final Color border;
  final String label;
  final bool hasBlockIcon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: border, width: 1.3),
          ),
          child: hasBlockIcon
              ? Icon(Icons.block_rounded, size: 11, color: border)
              : null,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
