import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/features/auth/domain/entities/auth_session.dart';
import 'package:bus_app/features/auth/domain/entities/auth_user.dart';
import 'package:bus_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/auth/presentation/screens/forgot_password_request_screen.dart';
import 'package:bus_app/features/auth/presentation/screens/forgot_password_reset_screen.dart';
import 'package:bus_app/features/auth/presentation/screens/login_screen.dart';
import 'package:bus_app/features/auth/presentation/screens/register_screen.dart';
import 'package:bus_app/features/auth/presentation/screens/verify_otp_screen.dart';

class _StubAuthRepository implements AuthRepository {
  Result<AuthSession>? loginResult;
  Result<AuthUser>? registerResult;
  Result<String>? verifyOtpResult;
  Result<int>? resendOtpResult;
  Result<String>? resetRequestResult;
  Result<String>? resetConfirmResult;

  String? lastRegisteredPhone;
  String? lastOtpCode;
  String? lastResendPurpose;

  @override
  Future<Result<AuthSession>> login({
    required String identifier,
    required String password,
  }) async =>
      loginResult!;

  @override
  Future<Result<AuthUser>> register({
    required String fullName,
    required String phone,
    String? email,
    required String gender,
    required String password,
  }) async {
    lastRegisteredPhone = phone;
    return registerResult!;
  }

  @override
  Future<Result<String>> verifyOtp({
    required String identifier,
    required String otpCode,
    String purpose = 'REGISTRATION',
  }) async {
    lastOtpCode = otpCode;
    return verifyOtpResult!;
  }

  @override
  Future<Result<int>> resendOtp({
    required String identifier,
    String purpose = 'REGISTRATION',
  }) async {
    lastResendPurpose = purpose;
    return resendOtpResult ?? const Result.success(60);
  }

  @override
  Future<Result<String>> requestPasswordReset({
    required String identifier,
  }) async =>
      resetRequestResult!;

  @override
  Future<Result<String>> confirmPasswordReset({
    required String identifier,
    required String otpCode,
    required String newPassword,
  }) async =>
      resetConfirmResult!;

  @override
  Future<void> clearLocalSession() async {}

  @override
  Future<AuthUser?> getStoredUser() async => null;

  @override
  Future<void> logout() async {}
}

Future<Widget> _buildTestApp({
  required _StubAuthRepository authRepo,
  required String initialLocation,
  Object? initialExtra,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  final router = GoRouter(
    initialLocation: initialLocation,
    initialExtra: initialExtra,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const Scaffold(body: Center(child: Text('HOME_PAGE'))),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, state) => LoginScreen(
          args: state.extra is LoginRouteArgs
              ? state.extra as LoginRouteArgs
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, state) => RegisterScreen(
          args: state.extra is RegisterRouteArgs
              ? state.extra as RegisterRouteArgs
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.verifyOtp,
        builder: (_, state) => VerifyOtpScreen(
          args: state.extra as VerifyOtpRouteArgs,
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordRequest,
        builder: (_, state) => ForgotPasswordRequestScreen(
          args: state.extra is LoginRouteArgs
              ? state.extra as LoginRouteArgs
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPasswordReset,
        builder: (_, state) => ForgotPasswordResetScreen(
          args: state.extra as ForgotPasswordResetArgs,
        ),
      ),
      GoRoute(
        path: AppRoutes.termsPolicy,
        builder: (_, _) => const Scaffold(body: Text('TERMS_PAGE')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      authRepositoryProvider.overrideWithValue(authRepo),
      connectivityStreamProvider.overrideWith((ref) => Stream.value(true)),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      localizationsDelegates: const [AppLocalizations.delegate],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Login shows seat-hold banner, D-02 on unverified, and logs in',
      (tester) async {
    final repo = _StubAuthRepository()
      ..loginResult = const Result.failure(
        AuthFailure(
          message: 'Account not verified',
          code: 'ACCOUNT_NOT_VERIFIED',
        ),
      )
      ..verifyOtpResult = const Result.success('Verified');

    await tester.pumpWidget(
      await _buildTestApp(
        authRepo: repo,
        initialLocation: AppRoutes.login,
        initialExtra: const LoginRouteArgs(
          returnTo: AppRoutes.home,
          fromSeatSelection: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Log in to hold your seats and continue booking.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).at(0), '+923001234567');
    await tester.enterText(find.byType(TextField).at(1), 'Pass1234');
    await tester.pump();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
    await tester.pumpAndSettle();

    // D-02 dialog opens for unverified account
    expect(find.text('Verify your account'), findsOneWidget);
    await tester.tap(find.text('Verify now'));
    await tester.pumpAndSettle();

    expect(find.text('Verify your number'), findsOneWidget);

    // Enter 6 digits into OTP boxes (auto-submits)
    final otpFields = find.byType(TextField);
    expect(otpFields, findsNWidgets(6));
    await tester.enterText(otpFields.first, '123456');
    await tester.pumpAndSettle();

    expect(repo.lastOtpCode, '123456');
    // Redirected back to Login with identifier pre-filled
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Register normalizes PK phone and maps duplicate error',
      (tester) async {
    final repo = _StubAuthRepository()
      ..registerResult = const Result.failure(
        ServerFailure(
          message: 'Validation failed',
          details: {
            'phone': ['User with this phone already exists.'],
          },
        ),
      );

    await tester.pumpWidget(
      await _buildTestApp(
        authRepo: repo,
        initialLocation: AppRoutes.register,
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Sara Khan');
    await tester.enterText(fields.at(1), '03001234567');
    await tester.enterText(fields.at(3), 'Pass1234');
    await tester.enterText(fields.at(4), 'Pass1234');
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Create account'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(repo.lastRegisteredPhone, '+923001234567');
    expect(find.text('This phone number is already registered.'), findsOneWidget);
  });

  testWidgets('Forgot password flow submits reset request and confirmation',
      (tester) async {
    final repo = _StubAuthRepository()
      ..resetRequestResult = const Result.success('Dispatched')
      ..resetConfirmResult = const Result.success('Reset done');

    await tester.pumpWidget(
      await _buildTestApp(
        authRepo: repo,
        initialLocation: AppRoutes.forgotPasswordRequest,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'sara@example.com');
    await tester.pump();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Send code'));
    await tester.pumpAndSettle();

    expect(find.text('Set new password'), findsOneWidget);

    final fields = find.byType(TextField);
    // 6 OTP boxes + 2 password fields = 8 TextFields
    expect(fields, findsNWidgets(8));
    await tester.enterText(fields.at(0), '654321');
    await tester.enterText(fields.at(6), 'NewPass123');
    await tester.enterText(fields.at(7), 'NewPass123');
    await tester.pump();

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Reset password'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reset password'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('VerifyOtpScreen enforces cooldown and triggers resend-otp',
      (tester) async {
    final repo = _StubAuthRepository()
      ..resendOtpResult = const Result.success(60);

    // Arriving from D-02 (allowImmediateResend: true) enables Resend immediately
    await tester.pumpWidget(
      await _buildTestApp(
        authRepo: repo,
        initialLocation: AppRoutes.verifyOtp,
        initialExtra: const VerifyOtpRouteArgs(
          identifier: '+923001234567',
          purpose: 'REGISTRATION',
          allowImmediateResend: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final resendFinder = find.widgetWithText(TextButton, 'Resend code');
    expect(resendFinder, findsOneWidget);

    await tester.tap(resendFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(repo.lastResendPurpose, 'REGISTRATION');
    expect(
      find.text('A new OTP has been sent to your phone/email.'),
      findsOneWidget,
    );
    expect(find.textContaining('Resend available in'), findsOneWidget);
  });
}
