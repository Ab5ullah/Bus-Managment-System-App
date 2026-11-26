import 'package:flutter/material.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_item.dart';

/// Expandable bottom sheet allowing per-seat gender override (locked to Female
/// for female-only or female-adjacent seats) and seat removal.
class SelectedSeatsSheet extends StatefulWidget {
  const SelectedSeatsSheet({
    super.key,
    required this.selectedSeats,
    required this.seatGenders,
    required this.currency,
    required this.onGenderChanged,
    required this.onRemoveSeat,
  });

  final List<SeatItem> selectedSeats;
  final Map<String, String> seatGenders;
  final String currency;
  final void Function(String seatId, String newGender) onGenderChanged;
  final void Function(String seatId) onRemoveSeat;

  @override
  State<SelectedSeatsSheet> createState() => _SelectedSeatsSheetState();
}

class _SelectedSeatsSheetState extends State<SelectedSeatsSheet> {
  late Map<String, String> _genders;
  late List<SeatItem> _seats;

  @override
  void initState() {
    super.initState();
    _genders = Map<String, String>.from(widget.seatGenders);
    _seats = List<SeatItem>.from(widget.selectedSeats);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        builder: (context, controller) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.selectedSeatsHeader,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Divider(color: safar.border),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  padding: const EdgeInsets.all(16),
                  itemCount: _seats.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final seat = _seats[index];
                    final lockedFemale = seat.isFemaleRestricted;
                    final currentGender = lockedFemale
                        ? 'FEMALE'
                        : (_genders[seat.id] ?? 'MALE');

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: safar.seatSelectedFill,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                seat.seatNumber,
                                style: AppTypography.mono(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    CurrencyFormatter.formatPkr(
                                      seat.fare,
                                      currency: widget.currency,
                                    ),
                                    style: AppTypography.mono(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  if (lockedFemale)
                                    Text(
                                      l10n.femaleLockedHelper,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: safar.ladiesBorder,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            DropdownButton<String>(
                              value: currentGender,
                              underline: const SizedBox.shrink(),
                              onChanged: lockedFemale
                                  ? null
                                  : (val) {
                                      if (val == null) return;
                                      setState(() => _genders[seat.id] = val);
                                      widget.onGenderChanged(seat.id, val);
                                    },
                              items: [
                                DropdownMenuItem(
                                  value: 'MALE',
                                  child: Text(l10n.genderMale),
                                ),
                                DropdownMenuItem(
                                  value: 'FEMALE',
                                  child: Text(l10n.genderFemale),
                                ),
                                DropdownMenuItem(
                                  value: 'OTHER',
                                  child: Text(l10n.genderOther),
                                ),
                              ],
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: safar.danger,
                              ),
                              onPressed: () {
                                setState(() => _seats.removeAt(index));
                                widget.onRemoveSeat(seat.id);
                                if (_seats.isEmpty) {
                                  Navigator.of(context).pop();
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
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
