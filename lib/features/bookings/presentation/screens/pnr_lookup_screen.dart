import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/validators.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/bookings/presentation/providers/bookings_provider.dart';

/// SCR-046: PNR Lookup — Customer-only booking search by 6–10 character PNR
/// (`CD-02`, `CD-05` ownership enforced without leaking foreign PNR presence).
class PnrLookupScreen extends ConsumerStatefulWidget {
  const PnrLookupScreen({super.key});

  @override
  ConsumerState<PnrLookupScreen> createState() => _PnrLookupScreenState();
}

class _PnrLookupScreenState extends ConsumerState<PnrLookupScreen> {
  final TextEditingController _pnrController = TextEditingController();
  bool _isSearching = false;
  bool _submitted = false;
  String? _fieldError;
  String? _lookupError;

  @override
  void dispose() {
    _pnrController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final pnr = _pnrController.text.trim().toUpperCase();
    setState(() {
      _submitted = true;
      _lookupError = null;
      _fieldError = Validators.isValidPnr(pnr) ? null : l10n.valInvalidPnr;
    });

    if (_fieldError != null) return;

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() => _isSearching = true);
    final res = await ref.read(getBookingDetailUseCaseProvider).call(pnr);
    if (!mounted) return;
    setState(() => _isSearching = false);

    res.when(
      success: (detail) {
        context.push(
          AppRoutes.bookingDetailPath(detail.pnr),
          extra: detail,
        );
      },
      failure: (failure) {
        final code = (failure.code ?? '').toUpperCase();
        final status = failure.statusCode;
        // CD-02 / CD-05: 403 or 404 both map to the same not-found message.
        final isNotFoundOrForbidden = status == 404 ||
            status == 403 ||
            failure is PermissionFailure ||
            code == 'NOT_FOUND';
        setState(() {
          _lookupError = isNotFoundOrForbidden
              ? l10n.bookingNotFoundPnr
              : ErrorMessageMapper.resolve(failure, l10n);
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final auth = ref.watch(authSessionProvider);

    return Scaffold(
      appBar: SafarAppBar(title: l10n.findBookingTitle),
      body: !auth.isAuthenticated
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.guestBookingsTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: l10n.logIn,
                      onPressed: () => context.push(
                        AppRoutes.login,
                        extra: const LoginRouteArgs(
                          returnTo: AppRoutes.pnrLookup,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _pnrController,
                    textCapitalization: TextCapitalization.characters,
                    style: AppTypography.mono(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: theme.colorScheme.onSurface,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                      LengthLimitingTextInputFormatter(10),
                      _UpperCaseFormatter(),
                    ],
                    decoration: InputDecoration(
                      labelText: l10n.pnrFieldLabel,
                      hintText: l10n.pnrFieldHint,
                      errorText: _fieldError,
                      prefixIcon: const Icon(Icons.confirmation_number_outlined),
                      suffixIcon: _pnrController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                _pnrController.clear();
                                setState(() {
                                  _fieldError = null;
                                  _lookupError = null;
                                });
                              },
                            )
                          : null,
                    ),
                    onChanged: (value) {
                      setState(() {
                        _lookupError = null;
                        if (_submitted) {
                          _fieldError = Validators.isValidPnr(value)
                              ? null
                              : l10n.valInvalidPnr;
                        }
                      });
                    },
                    onSubmitted: (_) => _submit(),
                  ),
                  if (_lookupError != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: safar.danger.withValues(alpha: 0.1),
                        borderRadius: AppRadii.control,
                        border: Border.all(
                          color: safar.danger.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: safar.danger,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _lookupError!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: safar.danger,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  PrimaryButton(
                    label: l10n.findBookingButton,
                    isLoading: _isSearching,
                    onPressed: _isSearching ? null : _submit,
                  ),
                ],
              ),
            ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
