import 'package:flutter/material.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';

/// Trip result card matching Functional Spec SCR-022 and Design Guide 4.1.
class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip, required this.onSelectSeats});

  final TripSummary trip;
  final VoidCallback onSelectSeats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final l10n = context.l10n;
    final primary = theme.colorScheme.primary;
    final soldOut = trip.isSoldOut;

    final seatsText = soldOut
        ? l10n.soldOut
        : trip.availableSeats == 1
        ? l10n.seatLeftSingle
        : '${trip.availableSeats} ${l10n.seatsLeft}';

    return Card(
      child: InkWell(
        onTap: soldOut ? null : onSelectSeats,
        borderRadius: AppRadii.card,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Departure -> Duration -> Arrival row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DateTimeUtils.formatTime24(trip.departureTimeUtc),
                          style: AppTypography.mono(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          trip.originCity,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (trip.originTerminalName.isNotEmpty)
                          Text(
                            trip.originTerminalName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: safar.mutedForeground,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Column(
                      children: [
                        Text(
                          trip.durationText,
                          style: AppTypography.tabular(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: safar.mutedForeground,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Container(
                              width: 44,
                              height: 1.5,
                              color: safar.border,
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 10,
                              color: primary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          DateTimeUtils.formatTime24(trip.arrivalTimeUtc),
                          style: AppTypography.mono(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          trip.destinationCity,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (trip.destinationTerminalName.isNotEmpty)
                          Text(
                            trip.destinationTerminalName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: safar.mutedForeground,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Meta badges row
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: safar.secondarySurface,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      l10n.busClassDisplay(trip.busType),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (trip.busRegistration.isNotEmpty)
                    Text(
                      trip.busRegistration,
                      style: AppTypography.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: safar.mutedForeground,
                      ),
                    ),
                  Text(
                    seatsText,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: soldOut ? safar.danger : safar.statusSuccess,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (trip.isPeakPricing)
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: safar.statusWarning.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        l10n.peakPricing,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: safar.statusWarning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: safar.border),
              const SizedBox(height: 12),
              // Fare + Select Seats CTA
              Row(
                children: [
                  Expanded(
                    child: Text(
                      CurrencyFormatter.formatPkr(
                        trip.fare,
                        currency: trip.currency,
                      ),
                      style: AppTypography.mono(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: soldOut ? null : onSelectSeats,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(124, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: Text(soldOut ? l10n.soldOut : l10n.selectSeats),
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
