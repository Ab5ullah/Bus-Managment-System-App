import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/utils/validators.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/auth/presentation/widgets/auth_message_banner.dart';
import 'package:bus_app/features/auth/presentation/widgets/otp_pin_input.dart';

/// SCR-014: Forgot Password — Confirm OTP & set new password screen.
class ForgotPasswordResetScreen extends ConsumerStatefulWidget {
  const ForgotPasswordResetScreen({
    super.key,
    required this.args,
  });

  final ForgotPasswordResetArgs args;

  @override
  ConsumerState<ForgotPasswordResetScreen> createState() =>
      _ForgotPasswordResetScreenState();
}

class _ForgotPasswordResetScreenState
    extends ConsumerState<ForgotPasswordResetScreen> {
  final _pinKey = GlobalKey<OtpPinInputState>();
  final _newPasswordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  Timer? _resendTimer;
  int _resendCooldown = AppConstants.otpResendCooldownSeconds;
  String _otpCode = '';
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _passwordTouched = false;
  bool _confirmTouched = false;
  bool _isLoading = false;
  bool _isResending = false;
  int _shakeNonce = 0;
  String? _errorBanner;
  String? _serverPasswordError;

  @override
  void initState() {
    super.initState();
    _startResendCooldown();
    _passwordFocus.addListener(() {
      if (!_passwordFocus.hasFocus && !_passwordTouched) {
        setState(() => _passwordTouched = true);
      }
    });
    _confirmFocus.addListener(() {
      if (!_confirmFocus.hasFocus && !_confirmTouched) {
        setState(() => _confirmTouched = true);
      }
    });
  }

  void _startResendCooldown([int seconds = AppConstants.otpResendCooldownSeconds]) {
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
    _resendTimer?.cancel();
    _newPasswordController.dispose();
    _confirmController.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  String? _validatePassword(AppLocalizations l10n) {
    if (_serverPasswordError != null) return _serverPasswordError;
    if (!Validators.isValidPassword(_newPasswordController.text)) {
      return l10n.valWeakPassword;
    }
    return null;
  }

  String? _validateConfirm(AppLocalizations l10n) {
    if (_confirmController.text != _newPasswordController.text ||
        _confirmController.text.isEmpty) {
      return l10n.valPasswordsMismatch;
    }
    return null;
  }

  bool get _isFormReady =>
      _otpCode.length == AppConstants.otpLength &&
      Validators.isValidPassword(_newPasswordController.text) &&
      _confirmController.text == _newPasswordController.text;

  Future<void> _resendCode() async {
    final l10n = context.l10n;
    if (_resendCooldown > 0 || _isResending) return;
    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() {
      _isResending = true;
      _errorBanner = null;
    });

    final result = await ref.read(resendOtpUseCaseProvider).call(
          identifier: widget.args.identifier,
          purpose: 'PASSWORD_RESET',
        );

    if (!mounted) return;
    setState(() => _isResending = false);

    result.when(
      success: (cooldownSeconds) {
        AppSnackbar.showSuccess(context, l10n.resendOtpSuccess);
        _pinKey.currentState?.clear();
        setState(() => _otpCode = '');
        _startResendCooldown(cooldownSeconds);
      },
      failure: (failure) {
        setState(() {
          _errorBanner = failure.fieldError('identifier') ??
              ErrorMessageMapper.resolve(failure, l10n);
        });
      },
    );
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    setState(() {
      _passwordTouched = true;
      _confirmTouched = true;
      _errorBanner = null;
      _serverPasswordError = null;
    });

    if (!_isFormReady) return;
    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() => _isLoading = true);

    final result = await ref.read(confirmPasswordResetUseCaseProvider).call(
          identifier: widget.args.identifier,
          otpCode: _otpCode,
          newPassword: _newPasswordController.text,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    result.when(
      success: (_) {
        AppSnackbar.showSuccess(context, l10n.resetPasswordSuccess);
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
        final passErr = failure.fieldError('new_password') ??
            failure.fieldError('password');
        setState(() {
          if (passErr != null) {
            _serverPasswordError = passErr;
          } else {
            _shakeNonce++;
            _errorBanner = ErrorMessageMapper.resolve(failure, l10n);
          }
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Scaffold(
      appBar: SafarAppBar(title: l10n.setNewPasswordTitle),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_errorBanner != null) ...[
                    AuthMessageBanner.error(_errorBanner!),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    l10n.verificationCodeLabel,
                    style: theme.textTheme.labelMedium,
                  ),
                  const SizedBox(height: 10),
                  OtpPinInput(
                    key: _pinKey,
                    enabled: !_isLoading,
                    hasError: _errorBanner != null,
                    shakeNonce: _shakeNonce,
                    onChanged: (val) => setState(() => _otpCode = val),
                    onCompleted: (_) => _passwordFocus.requestFocus(),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _newPasswordController,
                    focusNode: _passwordFocus,
                    enabled: !_isLoading,
                    obscureText: _obscureNew,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.newPasswordLabel,
                      errorText:
                          _passwordTouched ? _validatePassword(l10n) : null,
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureNew
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => setState(() => _obscureNew = !_obscureNew),
                      ),
                    ),
                    onChanged: (_) =>
                        setState(() => _serverPasswordError = null),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _confirmController,
                    focusNode: _confirmFocus,
                    enabled: !_isLoading,
                    obscureText: _obscureConfirm,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.confirmPasswordLabel,
                      errorText:
                          _confirmTouched ? _validateConfirm(l10n) : null,
                      prefixIcon: const Icon(Icons.lock_reset_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: l10n.resetPasswordButton,
                    isLoading: _isLoading,
                    onPressed: _isFormReady ? _submit : null,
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
