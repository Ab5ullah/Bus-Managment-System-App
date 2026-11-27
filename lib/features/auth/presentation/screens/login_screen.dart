import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/validators.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/auth/presentation/widgets/auth_message_banner.dart';

/// SCR-010: Passenger Login screen.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.args});

  final LoginRouteArgs? args;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _identifierFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _identifierTouched = false;
  bool _passwordTouched = false;
  String? _errorBanner;

  @override
  void initState() {
    super.initState();
    final prefilled = widget.args?.preFilledIdentifier;
    if (prefilled != null && prefilled.isNotEmpty) {
      _identifierController.text = prefilled;
    }
    _identifierFocus.addListener(() {
      if (!_identifierFocus.hasFocus && !_identifierTouched) {
        setState(() => _identifierTouched = true);
      }
    });
    _passwordFocus.addListener(() {
      if (!_passwordFocus.hasFocus && !_passwordTouched) {
        setState(() => _passwordTouched = true);
      }
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _identifierFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  String? _validateIdentifier(AppLocalizations l10n) {
    final value = _identifierController.text.trim();
    if (value.isEmpty || !Validators.isValidPhoneOrEmail(value)) {
      return l10n.valInvalidPhoneOrEmail;
    }
    return null;
  }

  String? _validatePassword(AppLocalizations l10n) {
    if (_passwordController.text.isEmpty) {
      return l10n.valEnterPassword;
    }
    return null;
  }

  bool _isFormReady(AppLocalizations l10n) =>
      _validateIdentifier(l10n) == null && _validatePassword(l10n) == null;

  Future<void> _submit() async {
    final l10n = context.l10n;
    setState(() {
      _identifierTouched = true;
      _passwordTouched = true;
      _errorBanner = null;
    });

    if (!_isFormReady(l10n)) return;

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() => _isLoading = true);

    final identifier = _identifierController.text.trim();
    final result = await ref
        .read(loginUseCaseProvider)
        .call(identifier: identifier, password: _passwordController.text);

    if (!mounted) return;
    setState(() => _isLoading = false);

    result.when(
      success: (session) {
        final router = GoRouter.of(context);
        final messenger = ScaffoldMessenger.maybeOf(context);
        final successBg = context.safarColors.statusSuccess;
        final returnTo = widget.args?.returnTo;

        ref.read(authSessionProvider.notifier).setAuthenticated(session);
        if (returnTo != null && returnTo.isNotEmpty) {
          // Suppress login snackbar when redirecting straight back to booking.
          router.go(returnTo);
        } else {
          router.go(AppRoutes.home);
          messenger
            ?..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(l10n.loginSuccess),
                backgroundColor: successBg,
                duration: const Duration(seconds: 4),
              ),
            );
        }
      },
      failure: (failure) async {
        final code = (failure.code ?? '').toUpperCase();
        final isUnverified =
            code == 'ACCOUNT_NOT_VERIFIED' ||
            code == 'USER_NOT_VERIFIED' ||
            code == 'OTP_NOT_VERIFIED' ||
            failure.message.toLowerCase().contains('not verified');

        if (isUnverified) {
          // Dialog D-02 -> Verify now -> SCR-012.
          final goVerify = await AppDialogs.showConfirmation(
            context,
            title: l10n.dialogVerifyAccountTitle,
            body: l10n.dialogVerifyAccountBody,
            confirmLabel: l10n.dialogVerifyNow,
          );
          if (goVerify && mounted) {
            final otpIdentifier =
                failure.fieldError('identifier') ?? identifier;
            context.push(
              AppRoutes.verifyOtp,
              extra: VerifyOtpRouteArgs(
                identifier: otpIdentifier,
                purpose: 'REGISTRATION',
                returnTo: widget.args?.returnTo,
                fromSeatSelection: widget.args?.fromSeatSelection ?? false,
                allowImmediateResend: true,
              ),
            );
          }
          return;
        }

        // Spec SCR-010: Clear password field on error.
        _passwordController.clear();
        setState(() {
          _errorBanner = ErrorMessageMapper.resolve(failure, l10n);
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final primary = theme.colorScheme.primary;
    final fromSeatSelection = widget.args?.fromSeatSelection ?? false;

    final identifierError = _identifierTouched
        ? _validateIdentifier(l10n)
        : null;
    final passwordError = _passwordTouched ? _validatePassword(l10n) : null;

    return Scaffold(
      appBar: SafarAppBar(
        title: l10n.loginTitle,
        onBackPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.home);
          }
        },
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.directions_bus_rounded,
                        size: 32,
                        color: primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    l10n.loginWelcome,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.loginSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                  if (fromSeatSelection) ...[
                    const SizedBox(height: 20),
                    AuthMessageBanner.info(l10n.loginSeatHoldBanner),
                  ],
                  if (_errorBanner != null) ...[
                    const SizedBox(height: 16),
                    AuthMessageBanner.error(_errorBanner!),
                  ],
                  const SizedBox(height: 24),
                  TextField(
                    controller: _identifierController,
                    focusNode: _identifierFocus,
                    enabled: !_isLoading,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [
                      AutofillHints.username,
                      AutofillHints.email,
                      AutofillHints.telephoneNumber,
                    ],
                    decoration: InputDecoration(
                      labelText: l10n.phoneOrEmailLabel,
                      hintText: l10n.phoneOrEmailHint,
                      errorText: identifierError,
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                    ),
                    onChanged: (_) => setState(() {
                      if (_errorBanner != null) _errorBanner = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    focusNode: _passwordFocus,
                    enabled: !_isLoading,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    decoration: InputDecoration(
                      labelText: l10n.passwordLabel,
                      errorText: passwordError,
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                      ),
                    ),
                    onChanged: (_) => setState(() {
                      if (_errorBanner != null) _errorBanner = null;
                    }),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => context.push(
                              AppRoutes.forgotPasswordRequest,
                              extra: LoginRouteArgs(
                                returnTo: widget.args?.returnTo,
                                fromSeatSelection: fromSeatSelection,
                                preFilledIdentifier: _identifierController.text
                                    .trim(),
                              ),
                            ),
                      child: Text(l10n.forgotPasswordLink),
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: l10n.logIn,
                    isLoading: _isLoading,
                    onPressed: _isFormReady(l10n) ? _submit : null,
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.noAccountPrompt,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: safar.mutedForeground,
                        ),
                      ),
                      TextButton(
                        onPressed: _isLoading
                            ? null
                            : () => context.push(
                                AppRoutes.register,
                                extra: RegisterRouteArgs(
                                  returnTo: widget.args?.returnTo,
                                  fromSeatSelection: fromSeatSelection,
                                ),
                              ),
                        child: Text(l10n.createAccount),
                      ),
                    ],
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
