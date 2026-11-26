import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/phone_normalizer.dart';
import 'package:bus_app/core/utils/validators.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/auth/presentation/widgets/auth_message_banner.dart';

/// SCR-011: Passenger Registration screen (always creates `PASSENGER` role).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({
    super.key,
    this.args,
  });

  final RegisterRouteArgs? args;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  String _gender = 'MALE';
  bool _acceptedTerms = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  bool _nameTouched = false;
  bool _phoneTouched = false;
  bool _emailTouched = false;
  bool _passwordTouched = false;
  bool _confirmTouched = false;
  bool _submitted = false;

  String? _topBanner;
  String? _serverPhoneError;
  String? _serverEmailError;
  String? _serverNameError;
  String? _serverPasswordError;

  @override
  void initState() {
    super.initState();
    _attachBlurListener(_nameFocus, () => _nameTouched = true);
    _attachBlurListener(_phoneFocus, () => _phoneTouched = true);
    _attachBlurListener(_emailFocus, () => _emailTouched = true);
    _attachBlurListener(_passwordFocus, () => _passwordTouched = true);
    _attachBlurListener(_confirmFocus, () => _confirmTouched = true);
  }

  void _attachBlurListener(FocusNode node, VoidCallback markTouched) {
    node.addListener(() {
      if (!node.hasFocus) {
        setState(markTouched);
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  String? _validateName(AppLocalizations l10n) {
    if (_serverNameError != null) return _serverNameError;
    if (!Validators.isValidFullName(_nameController.text)) {
      return l10n.valEnterFullName;
    }
    return null;
  }

  String? _validatePhone(AppLocalizations l10n) {
    if (_serverPhoneError != null) return _serverPhoneError;
    if (!Validators.isValidPkMobile(_phoneController.text)) {
      return l10n.valInvalidMobile;
    }
    return null;
  }

  String? _validateEmail(AppLocalizations l10n) {
    if (_serverEmailError != null) return _serverEmailError;
    final trimmed = _emailController.text.trim();
    if (trimmed.isNotEmpty && !Validators.isValidEmail(trimmed)) {
      return l10n.valInvalidEmail;
    }
    return null;
  }

  String? _validatePassword(AppLocalizations l10n) {
    if (_serverPasswordError != null) return _serverPasswordError;
    if (!Validators.isValidPassword(_passwordController.text)) {
      return l10n.valWeakPassword;
    }
    return null;
  }

  String? _validateConfirm(AppLocalizations l10n) {
    if (_confirmController.text != _passwordController.text ||
        _confirmController.text.isEmpty) {
      return l10n.valPasswordsMismatch;
    }
    return null;
  }

  bool _isFormValid(AppLocalizations l10n) {
    return Validators.isValidFullName(_nameController.text) &&
        Validators.isValidPkMobile(_phoneController.text) &&
        (_emailController.text.trim().isEmpty ||
            Validators.isValidEmail(_emailController.text)) &&
        Validators.isValidPassword(_passwordController.text) &&
        _confirmController.text == _passwordController.text &&
        _acceptedTerms;
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    setState(() {
      _submitted = true;
      _nameTouched = true;
      _phoneTouched = true;
      _emailTouched = true;
      _passwordTouched = true;
      _confirmTouched = true;
      _topBanner = null;
      _serverNameError = null;
      _serverPhoneError = null;
      _serverEmailError = null;
      _serverPasswordError = null;
    });

    if (!_isFormValid(l10n)) return;

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() => _isLoading = true);

    final normalizedPhone = PhoneNormalizer.normalize(_phoneController.text);
    final emailText = _emailController.text.trim();

    final result = await ref.read(registerUseCaseProvider).call(
          fullName: _nameController.text,
          phone: normalizedPhone,
          email: emailText.isEmpty ? null : emailText,
          gender: _gender,
          password: _passwordController.text,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    result.when(
      success: (userResult) {
        AppSnackbar.showSuccess(context, l10n.registerSuccess);
        context.push(
          AppRoutes.verifyOtp,
          extra: VerifyOtpRouteArgs(
            identifier: userResult.phone.isNotEmpty
                ? userResult.phone
                : normalizedPhone,
            purpose: 'REGISTRATION',
            returnTo: widget.args?.returnTo,
            fromSeatSelection: widget.args?.fromSeatSelection ?? false,
          ),
        );
      },
      failure: (failure) {
        final phoneErr = failure.fieldError('phone');
        final emailErr = failure.fieldError('email');
        final nameErr = failure.fieldError('full_name');
        final passErr = failure.fieldError('password');

        setState(() {
          if (phoneErr != null) {
            _serverPhoneError = _isDuplicate(phoneErr)
                ? l10n.valDuplicatePhone
                : phoneErr;
          }
          if (emailErr != null) {
            _serverEmailError = _isDuplicate(emailErr)
                ? l10n.valDuplicateEmail
                : emailErr;
          }
          _serverNameError = nameErr;
          _serverPasswordError = passErr;

          if (phoneErr == null &&
              emailErr == null &&
              nameErr == null &&
              passErr == null) {
            _topBanner = ErrorMessageMapper.resolve(failure, l10n);
          }
        });
      },
    );
  }

  static bool _isDuplicate(String raw) {
    final lower = raw.toLowerCase();
    return lower.contains('already') ||
        lower.contains('exists') ||
        lower.contains('registered') ||
        lower.contains('unique');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return Scaffold(
      appBar: SafarAppBar(title: l10n.registerTitle),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 20, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.registerHeading,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.registerSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                  if (_topBanner != null) ...[
                    const SizedBox(height: 16),
                    AuthMessageBanner.error(_topBanner!),
                  ],
                  const SizedBox(height: 20),
                  TextField(
                    controller: _nameController,
                    focusNode: _nameFocus,
                    enabled: !_isLoading,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.fullNameLabel,
                      errorText: _nameTouched ? _validateName(l10n) : null,
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                    onChanged: (_) => setState(() => _serverNameError = null),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _phoneController,
                    focusNode: _phoneFocus,
                    enabled: !_isLoading,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.phoneLabel,
                      hintText: l10n.phoneHint,
                      errorText: _phoneTouched ? _validatePhone(l10n) : null,
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                    onChanged: (_) => setState(() => _serverPhoneError = null),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _emailController,
                    focusNode: _emailFocus,
                    enabled: !_isLoading,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.emailOptionalLabel,
                      errorText: _emailTouched ? _validateEmail(l10n) : null,
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                    onChanged: (_) => setState(() => _serverEmailError = null),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.genderLabel,
                    style: theme.textTheme.labelMedium,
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
                    selected: {_gender},
                    onSelectionChanged: _isLoading
                        ? null
                        : (selection) => setState(() => _gender = selection.first),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    focusNode: _passwordFocus,
                    enabled: !_isLoading,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.passwordLabel,
                      errorText:
                          _passwordTouched ? _validatePassword(l10n) : null,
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
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _acceptedTerms,
                        onChanged: _isLoading
                            ? null
                            : (val) =>
                                setState(() => _acceptedTerms = val ?? false),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text.rich(
                            TextSpan(
                              text: l10n.termsPrefix,
                              style: theme.textTheme.bodyMedium,
                              children: [
                                TextSpan(
                                  text: l10n.termsAndPolicyLink,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.underline,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () =>
                                        context.push(AppRoutes.termsPolicy),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_submitted && !_acceptedTerms)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 14,
                        bottom: 8,
                      ),
                      child: Text(
                        l10n.valAcceptTerms,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: safar.danger,
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: l10n.createAccount,
                    isLoading: _isLoading,
                    onPressed: _isFormValid(l10n) ? _submit : null,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.alreadyHaveAccountPrompt,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: safar.mutedForeground,
                        ),
                      ),
                      TextButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(
                                    AppRoutes.login,
                                    extra: LoginRouteArgs(
                                      returnTo: widget.args?.returnTo,
                                      fromSeatSelection:
                                          widget.args?.fromSeatSelection ??
                                              false,
                                    ),
                                  );
                                }
                              },
                        child: Text(l10n.logIn),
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
