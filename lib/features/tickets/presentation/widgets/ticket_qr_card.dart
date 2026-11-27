import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/status_badge.dart';
import 'package:bus_app/features/tickets/domain/entities/ticket.dart';

/// Boarding-pass card rendering ticket QR code (`qr_data_uri` / `qr_code_base64`
/// with automatic `qr_token` fallback via `qr_flutter`), passenger/seat metadata,
/// cancelled overlay if inactive, and PDF download trigger.
class TicketQrCard extends StatelessWidget {
  const TicketQrCard({
    super.key,
    required this.ticket,
    this.onDownloadPdf,
    this.isDownloadingPdf = false,
    this.routeFallback = '',
  });

  final Ticket ticket;
  final VoidCallback? onDownloadPdf;
  final bool isDownloadingPdf;
  final String routeFallback;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final l10n = context.l10n;
    final routeDisplay =
        ticket.routeName.isNotEmpty ? ticket.routeName : routeFallback;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.ticketNumberLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: safar.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ticket.ticketNumber,
                        style: AppTypography.mono(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(status: ticket.status),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: _QrCodeBox(ticket: ticket),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: safar.secondarySurface,
                borderRadius: AppRadii.control,
                border: Border.all(color: safar.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.passengerLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: safar.mutedForeground,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              ticket.passengerName,
                              style: theme.textTheme.titleSmall,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            l10n.seatLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: safar.mutedForeground,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ticket.seatNumber,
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
                  if (routeDisplay.isNotEmpty ||
                      ticket.departureTimeUtc != null) ...[
                    const SizedBox(height: 8),
                    Divider(height: 1, color: safar.border),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (routeDisplay.isNotEmpty)
                          Expanded(
                            child: Text(
                              routeDisplay,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: safar.mutedForeground,
                              ),
                            ),
                          ),
                        if (ticket.departureTimeUtc != null)
                          Text(
                            DateTimeUtils.formatDateTime(
                              ticket.departureTimeUtc!,
                              locale: l10n.locale.languageCode,
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: safar.mutedForeground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (onDownloadPdf != null && !ticket.isCancelled) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: isDownloadingPdf ? null : onDownloadPdf,
                  icon: isDownloadingPdf
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: Text(
                    isDownloadingPdf
                        ? l10n.downloadingPdf
                        : l10n.downloadPdfPass,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QrCodeBox extends StatelessWidget {
  const _QrCodeBox({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final safar = context.safarColors;

    if (ticket.isCancelled) {
      return Container(
        width: 180,
        height: 180,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: safar.danger.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: safar.danger.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: Center(
          child: StatusBadge(status: ticket.status),
        ),
      );
    }

    final bytes = ticket.tryDecodeQrBytes();
    final token = ticket.qrToken.trim();

    Widget qrContent;
    if (bytes != null) {
      qrContent = Image.memory(
        bytes,
        width: 156,
        height: 156,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => token.isNotEmpty
            ? QrImageView(
                data: token,
                size: 156,
                backgroundColor: Colors.white,
              )
            : _QrMissingPlaceholder(label: l10n.qrUnavailable),
      );
    } else if (token.isNotEmpty) {
      qrContent = QrImageView(
        data: token,
        size: 156,
        backgroundColor: Colors.white,
      );
    } else {
      qrContent = _QrMissingPlaceholder(label: l10n.qrUnavailable);
    }

    return Container(
      width: 180,
      height: 180,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        // Always high-contrast white so terminal QR scanners can read it in dark mode.
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: safar.border),
      ),
      child: Center(child: qrContent),
    );
  }
}

class _QrMissingPlaceholder extends StatelessWidget {
  const _QrMissingPlaceholder({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final safar = context.safarColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.qr_code_2_rounded, size: 52, color: safar.mutedForeground),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: safar.mutedForeground,
              ),
        ),
      ],
    );
  }
}
