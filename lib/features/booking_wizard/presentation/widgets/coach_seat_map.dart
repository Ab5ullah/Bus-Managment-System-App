import 'package:flutter/material.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';

/// Interactive coach cabin map supporting 2+2, 2+1, and 1+1 sleeper aisle
/// layouts and dynamic women-safety seating states (Design Guide 4.2).
class CoachSeatMap extends StatelessWidget {
  const CoachSeatMap({
    super.key,
    required this.seats,
    required this.activeDeck,
    required this.activeGender,
    required this.selectedSeatIds,
    required this.onSeatTap,
    required this.onFemaleRestrictedTap,
  });

  final List<SeatItem> seats;
  final int activeDeck;
  final String activeGender;
  final Set<String> selectedSeatIds;
  final ValueChanged<SeatItem> onSeatTap;
  final VoidCallback onFemaleRestrictedTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    final deckSeats = seats.where((s) => s.deck == activeDeck).toList();
    if (deckSeats.isEmpty) {
      return const SizedBox.shrink();
    }

    final maxCol = deckSeats.fold<int>(
      1,
      (best, s) => s.column > best ? s.column : best,
    );
    // Insert aisle spacer after column 1 for 2-column sleepers, else after col 2
    final aisleAfterColumn = maxCol <= 2 ? 1 : 2;

    final rowsMap = <int, List<SeatItem>>{};
    for (final seat in deckSeats) {
      rowsMap.putIfAbsent(seat.row, () => []).add(seat);
    }
    final sortedRows = rowsMap.keys.toList()..sort();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: AppRadii.cabin,
        border: Border.all(color: safar.border, width: 1.2),
      ),
      child: Directionality(
        // Keep physical coach cabin & seat orientation consistent left-to-right (TC-28).
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            // Cabin front: Front Entrance & Driver steering badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _CabinBadge(
                  icon: Icons.door_front_door_outlined,
                  label: l10n.frontEntrance,
                ),
                _CabinBadge(
                  icon: Icons.drive_eta_outlined,
                  label: l10n.driverLabel,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: safar.border),
            const SizedBox(height: 14),
            Column(
              children: sortedRows.map((rowNum) {
                final rowSeats = rowsMap[rowNum]!
                  ..sort((a, b) => a.column.compareTo(b.column));
                final seatByCol = {for (final s in rowSeats) s.column: s};

                final children = <Widget>[];
                for (var col = 1; col <= maxCol; col++) {
                  final seat = seatByCol[col];
                  children.add(
                    Expanded(
                      child: seat == null
                          ? const SizedBox(height: 50)
                          : _SeatTile(
                              seat: seat,
                              isSelected: selectedSeatIds.contains(seat.id),
                              activeGender: activeGender,
                              onTap: () => onSeatTap(seat),
                              onRestrictedTap: onFemaleRestrictedTap,
                            ),
                    ),
                  );
                  if (col == aisleAfterColumn && col < maxCol) {
                    children.add(const SizedBox(width: 24));
                  } else if (col < maxCol) {
                    children.add(const SizedBox(width: 8));
                  }
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: children),
                );
              }).toList(growable: false),
            ),
          ],
        ),
      ),
    );
  }
}

class _CabinBadge extends StatelessWidget {
  const _CabinBadge({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final safar = context.safarColors;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: safar.secondarySurface,
        borderRadius: AppRadii.control,
        border: Border.all(color: safar.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: safar.mutedForeground),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: safar.mutedForeground,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({
    required this.seat,
    required this.isSelected,
    required this.activeGender,
    required this.onTap,
    required this.onRestrictedTap,
  });

  final SeatItem seat;
  final bool isSelected;
  final String activeGender;
  final VoidCallback onTap;
  final VoidCallback onRestrictedTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final safar = context.safarColors;

    final isBlocked = seat.isBlocked;
    final isOccupied = seat.isOccupied;
    final isFemaleRestricted = seat.isFemaleRestricted;
    final selectable = seat.isSelectableFor(activeGender);

    late Color bgColor;
    late Color borderColor;
    late Color textColor;
    double opacity = 1.0;
    Widget? badge;
    String semanticState;

    if (isBlocked) {
      bgColor = safar.muted;
      borderColor = safar.border;
      textColor = safar.mutedForeground;
      opacity = 0.65;
      badge = Icon(Icons.block_rounded, size: 14, color: safar.mutedForeground);
      semanticState = l10n.seatBlocked;
    } else if (isOccupied) {
      final occGender = (seat.occupiedGender ?? '').toUpperCase();
      final isFemOcc = occGender == 'FEMALE';
      bgColor = isFemOcc ? safar.ladiesFill.withValues(alpha: 0.65) : safar.muted;
      borderColor = isFemOcc
          ? safar.ladiesBorder.withValues(alpha: 0.4)
          : safar.border;
      textColor = safar.mutedForeground;
      opacity = 0.75;
      final genderChar = occGender.isNotEmpty ? occGender.substring(0, 1) : '';
      if (genderChar.isNotEmpty) {
        badge = Text(
          genderChar,
          style: AppTypography.mono(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: isFemOcc ? safar.ladiesBorder : safar.mutedForeground,
          ),
        );
      }
      semanticState = l10n.seatBooked;
    } else if (isSelected) {
      bgColor = safar.seatSelectedFill;
      borderColor = safar.seatSelectedBorder;
      textColor = Colors.white;
      semanticState = l10n.seatSelected;
    } else if (isFemaleRestricted) {
      bgColor = safar.ladiesFill;
      borderColor = safar.ladiesBorder;
      textColor = safar.ladiesBorder;
      opacity = selectable ? 1.0 : 0.7;
      badge = Icon(Icons.female_rounded, size: 13, color: safar.ladiesBorder);
      semanticState = l10n.seatFemaleOnly;
    } else {
      bgColor = safar.seatAvailableFill;
      borderColor = safar.seatAvailableBorder;
      textColor = Theme.of(context).colorScheme.onSurface;
      semanticState = l10n.seatAvailable;
    }

    return Semantics(
      button: selectable || isFemaleRestricted,
      selected: isSelected,
      label: '${l10n.seatTitlePrefix} ${seat.seatNumber}, $semanticState',
      child: Opacity(
        opacity: opacity,
        child: Material(
          color: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadii.control,
            side: BorderSide(color: borderColor, width: isSelected ? 2 : 1.3),
          ),
          child: InkWell(
            borderRadius: AppRadii.control,
            onTap: (isBlocked || isOccupied)
                ? null
                : selectable
                    ? onTap
                    : (isFemaleRestricted ? onRestrictedTap : null),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 50, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      seat.seatNumber,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(height: 2),
                      badge,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
