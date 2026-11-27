import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/tickets/domain/entities/ticket.dart';
import 'package:bus_app/features/tickets/presentation/providers/tickets_provider.dart';
import 'package:bus_app/features/tickets/presentation/widgets/ticket_qr_card.dart';

/// SCR-042: Tickets (QR) — horizontal swiping pager across issued boarding
/// passes, page dots, offline QR cache fallback, and max screen brightness while open.
class TicketsScreen extends ConsumerStatefulWidget {
  const TicketsScreen({
    super.key,
    required this.pnr,
    this.routeFallback = '',
  });

  final String pnr;
  final String routeFallback;

  @override
  ConsumerState<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends ConsumerState<TicketsScreen> {
  final PageController _pageController = PageController(viewportFraction: 0.94);
  late final QrScreenBrightnessController _brightnessController;

  List<Ticket> _tickets = const [];
  bool _isLoading = true;
  bool _isShowingCached = false;
  String? _errorMessage;
  String? _downloadingTicketNo;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _brightnessController = ref.read(qrScreenBrightnessProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _brightnessController.setMaxBrightness();
      _loadTickets();
    });
  }

  @override
  void dispose() {
    _brightnessController.restoreBrightness();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isShowingCached = false;
    });

    final pnr = widget.pnr.trim().toUpperCase();
    final res = await ref.read(getTicketsByBookingUseCaseProvider).call(pnr);
    if (!mounted) return;

    await res.when(
      success: (list) async {
        setState(() {
          _tickets = list;
          _isLoading = false;
          _isShowingCached = false;
          _currentPage = 0;
        });
      },
      failure: (failure) async {
        final isOfflineErr =
            failure is NetworkFailure || failure is TimeoutFailure;
        if (isOfflineErr) {
          final cached =
              await ref.read(getCachedTicketsUseCaseProvider).call(pnr);
          if (!mounted) return;
          if (cached.isNotEmpty) {
            setState(() {
              _tickets = cached;
              _isLoading = false;
              _isShowingCached = true;
              _currentPage = 0;
            });
            return;
          }
        }
        setState(() {
          _isLoading = false;
          _errorMessage = ErrorMessageMapper.resolve(failure, context.l10n);
        });
      },
    );
  }

  Future<void> _downloadPdf(String ticketNumber) async {
    if (_downloadingTicketNo != null) return;
    final l10n = context.l10n;
    setState(() => _downloadingTicketNo = ticketNumber);

    final res =
        await ref.read(pdfPassExporterProvider).exportAndShare(ticketNumber);
    if (!mounted) return;
    setState(() => _downloadingTicketNo = null);

    res.when(
      success: (_) {},
      failure: (_) => AppSnackbar.showError(context, l10n.pdfDownloadFailed),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Scaffold(
      appBar: SafarAppBar(
        title: l10n.yourTicketsTitle,
        subtitle: widget.pnr.toUpperCase(),
      ),
      body: Column(
        children: [
          if (_isShowingCached)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: safar.secondarySurface,
              child: Row(
                children: [
                  Icon(
                    Icons.offline_pin_outlined,
                    size: 16,
                    color: safar.mutedForeground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.showingOfflineCached,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: safar.mutedForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _buildContent(context, l10n, theme, safar),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    SafarThemeExtension safar,
  ) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: SkeletonLoader(height: 360),
      );
    }

    if (_errorMessage != null && _tickets.isEmpty) {
      return ErrorView(
        message: _errorMessage!,
        onRetry: _loadTickets,
      );
    }

    if (_tickets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.qr_code_2_rounded,
                    size: 48,
                    color: safar.mutedForeground,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.noTicketsIssuedYet,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            '${l10n.ticketCounterPrefix} ${_currentPage + 1} ${l10n.ofWord} ${_tickets.length}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: safar.mutedForeground,
            ),
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _tickets.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              final ticket = _tickets[index];
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 12,
                ),
                child: TicketQrCard(
                  ticket: ticket,
                  routeFallback: widget.routeFallback,
                  isDownloadingPdf: _downloadingTicketNo == ticket.ticketNumber,
                  onDownloadPdf: () => _downloadPdf(ticket.ticketNumber),
                ),
              );
            },
          ),
        ),
        if (_tickets.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 18, top: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_tickets.length, (i) {
                final selected = i == _currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: selected ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: selected
                        ? theme.colorScheme.primary
                        : safar.border,
                    borderRadius: AppRadii.control,
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}
