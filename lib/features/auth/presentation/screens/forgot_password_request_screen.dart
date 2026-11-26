import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/validators.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/auth/presentation/widgets/auth_message_banner.dart';

/// SCR-013: Forgot Password — Request reset OTP screen.
class ForgotPasswordRequestScreen extends ConsumerStatefulWidget {
  const ForgotPasswordRequestScreen({
    super.key,
    this.args,
  });

  final LoginRouteArgs? args;

  @override
  ConsumerState<ForgotPasswordRequestScreen> createState() =>
      _ForgotPasswordRequestScreenState();
}

class _ForgotPasswordRequestScreenState
    extends ConsumerState<ForgotPasswordRequestScreen> {
  final _identifierController = TextEditingController();
  final _focusNode = FocusNode();
  bool _touched = false;
  bool _isLoading = false;
  String? _errorBanner;

  @override
  void initState() {
    super.initState();
    final initial = widget.args?.preFilledIdentifier;
    if (initial != null && initial.isNotEmpty) {
      _identifierController.text = initial;
    }
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && !_touched) {
        setState(() => _touched = true);
      }
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool get _isValid =>
      Validators.isValidPhoneOrEmail(_identifierController.text.trim());

  Future<void> _submit() async {
    final l10n = context.l10n;
    setState(() {
      _touched = true;
      _errorBanner = null;
    });
    if (!_isValid) return;

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() => _isLoading = true);
    final identifier = _identifierController.text.trim();

    final result = await ref
        .read(requestPasswordResetUseCaseProvider)
        .call(identifier: identifier);

    if (!mounted) return;
    setState(() => _isLoading = false);

    result.when(
      success: (_) {
        AppSnackbar.showSuccess(context, l10n.resetCodeDispatched);
        context.push(
          AppRoutes.forgotPasswordReset,
          extra: ForgotPasswordResetArgs(
            identifier: identifier,
            returnTo: widget.args?.returnTo,
            fromSeatSelection: widget.args?.fromSeatSelection ?? false,
          ),
        );
      },
      failure: (failure) {
        setState(() {
          _errorBanner = failure is RateLimitFailure
              ? ErrorMessageMapper.resolve(failure, l10n)
              : l10n.resetCodeError;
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
      appBar: SafarAppBar(title: l10n.resetPasswordTitle),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.resetPasswordBody,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: safar.mutedForeground,
                    ),
                  ),
                  if (_errorBanner != null) ...[
                    const SizedBox(height: 16),
                    AuthMessageBanner.error(_errorBanner!),
                  ],
                  const SizedBox(height: 20),
                  TextField(
                    controller: _identifierController,
                    focusNode: _focusNode,
                    enabled: !_isLoading,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.phoneOrEmailLabel,
                      hintText: l10n.phoneOrEmailHint,
                      errorText:
                          _touched && !_isValid ? l10n.valInvalidPhoneOrEmail : null,
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                    ),
                    onChanged: (_) => setState(() {
                      if (_errorBanner != null) _errorBanner = null;
                    }),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: l10n.sendCodeButton,
                    isLoading: _isLoading,
                    onPressed: _isValid ? _submit : null,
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
