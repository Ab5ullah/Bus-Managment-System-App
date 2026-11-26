import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/utils/phone_normalizer.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/auth/presentation/widgets/otp_pin_input.dart';

/// SCR-012: 6-digit OTP Verification screen for registration.
class VerifyOtpScreen extends ConsumerStatefulWidget {
  const VerifyOtpScreen({
    super.key,
    required this.args,
  });

  final VerifyOtpRouteArgs args;

  @override
  ConsumerState<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends ConsumerState<VerifyOtpScreen> {
  final _pinKey = GlobalKey<OtpPinInputState>();

  Timer? _expiryTimer;
  Timer? _resendTimer;
  int _remainingSeconds = AppConstants.otpValidityMinutes * 60;
  late int _resendCooldown;
  String _otpCode = '';
  bool _isLoading = false;
  bool _isResending = false;
  String? _errorText;
  int _shakeNonce = 0;

  @override
  void initState() {
    super.initState();
    _startExpiryTimer();
    _resendCooldown = widget.args.allowImmediateResend
        ? 0
        : AppConstants.otpResendCooldownSeconds;
    if (_resendCooldown > 0) {
      _startResendCooldown(_resendCooldown);
    }
  }

  void _startExpiryTimer() {
    _expiryTimer?.cancel();
    _remainingSeconds = AppConstants.otpValidityMinutes * 60;
    _expiryTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _expiryTimer?.cancel();
        setState(() => _remainingSeconds = 0);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _startResendCooldown(int seconds) {
    _resendTimer?.cancel();
    setState(() => _resendCooldown = seconds);
    if (seconds <= 0) return;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_resendCooldown <= 1) {
        _resendTimer?.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    _resendTimer?.cancel();
    super.dispose();
  }

  Future<void> _resendCode() async {
    final l10n = context.l10n;
    if (_resendCooldown > 0 || _isResending || _isLoading) return;
    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() {
      _isResending = true;
      _errorText = null;
    });

    final result = await ref.read(resendOtpUseCaseProvider).call(
          identifier: widget.args.identifier,
          purpose: widget.args.purpose,
        );

    if (!mounted) return;
    setState(() => _isResending = false);

    result.when(
      success: (cooldownSeconds) {
        AppSnackbar.showSuccess(context, l10n.resendOtpSuccess);
        _pinKey.currentState?.clear();
        setState(() {
          _otpCode = '';
          _errorText = null;
        });
        _startExpiryTimer();
        _startResendCooldown(cooldownSeconds);
      },
      failure: (failure) {
        final msg = failure.fieldError('identifier') ??
            ErrorMessageMapper.resolve(failure, l10n);
        setState(() => _errorText = msg);
      },
    );
  }

  Future<void> _confirmLeave() async {
    final l10n = context.l10n;
    final leave = await AppDialogs.showConfirmation(
      context,
      title: l10n.dialogLeaveVerificationTitle,
      body: l10n.dialogLeaveVerificationBody,
      confirmLabel: l10n.dialogLeave,
      cancelLabel: l10n.dialogStay,
    );
    if (leave && mounted) {
      context.go(
        AppRoutes.login,
        extra: LoginRouteArgs(
          preFilledIdentifier: widget.args.identifier,
          returnTo: widget.args.returnTo,
          fromSeatSelection: widget.args.fromSeatSelection,
        ),
      );
    }
  }

  Future<void> _submit([String? completedCode]) async {
    final l10n = context.l10n;
    final code = completedCode ?? _otpCode;
    if (code.length != AppConstants.otpLength ||
        _remainingSeconds == 0 ||
        _isLoading) {
      return;
    }

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    final result = await ref.read(verifyOtpUseCaseProvider).call(
          identifier: widget.args.identifier,
          otpCode: code,
          purpose: widget.args.purpose,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    result.when(
      success: (_) {
        AppSnackbar.showSuccess(context, l10n.otpVerifiedSuccess);
        context.go(
          AppRoutes.login,
          extra: LoginRouteArgs(
            preFilledIdentifier: widget.args.identifier,
            returnTo: widget.args.returnTo,
            fromSeatSelection: widget.args.fromSeatSelection,
          ),
        );
      },
      failure: (failure) {
        _pinKey.currentState?.clear();
        setState(() {
          _otpCode = '';
          _shakeNonce++;
          _errorText = ErrorMessageMapper.resolve(failure, l10n);
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final isExpired = _remainingSeconds == 0;
    final masked = PhoneNormalizer.maskIdentifier(widget.args.identifier);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: SafarAppBar(
          title: l10n.verifyOtpTitle,
          onBackPressed: _confirmLeave,
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${l10n.verifyOtpSentPrefix} $masked.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isExpired
                          ? l10n.codeExpired
                          : '${l10n.codeExpiresIn} ${DateTimeUtils.formatCountdown(_remainingSeconds)}',
                      textAlign: TextAlign.center,
                      style: AppTypography.mono(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isExpired
                            ? safar.danger
                            : safar.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 28),
                    OtpPinInput(
                      key: _pinKey,
                      enabled: !_isLoading && !isExpired,
                      hasError: _errorText != null,
                      shakeNonce: _shakeNonce,
                      onChanged: (val) {
                        setState(() {
                          _otpCode = val;
                          if (_errorText != null && val.isNotEmpty) {
                            _errorText = null;
                          }
                        });
                      },
                      onCompleted: _submit,
                    ),
                    if (_errorText != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorText!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: safar.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    PrimaryButton(
                      label: l10n.verifyButton,
                      isLoading: _isLoading,
                      onPressed: (!isExpired &&
                              _otpCode.length == AppConstants.otpLength)
                          ? () => _submit()
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: TextButton(
                        onPressed:
                            (_resendCooldown == 0 && !_isResending && !_isLoading)
                                ? _resendCode
                                : null,
                        child: Text(
                          _resendCooldown == 0
                              ? l10n.resendCodeButton
                              : '${l10n.resendAvailableIn} ${DateTimeUtils.formatCountdown(_resendCooldown)}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: _resendCooldown == 0
                                ? theme.colorScheme.primary
                                : safar.mutedForeground,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go(
                                  AppRoutes.register,
                                  extra: RegisterRouteArgs(
                                    returnTo: widget.args.returnTo,
                                    fromSeatSelection:
                                        widget.args.fromSeatSelection,
                                  ),
                                );
                              }
                            },
                      child: Text(l10n.changeNumberLink),
                    ),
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
