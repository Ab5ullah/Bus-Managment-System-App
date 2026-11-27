import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/core/storage/token_storage.dart';
import 'package:bus_app/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:bus_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:bus_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:bus_app/features/auth/domain/entities/auth_session.dart';
import 'package:bus_app/features/auth/domain/entities/auth_user.dart';
import 'package:bus_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:bus_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:bus_app/features/bootstrap/presentation/providers/bootstrap_provider.dart';

// -----------------------------------------------------------------------------
// Route Navigation Args (preserves return-to across Auth flows per CD-02/CD-04)
// -----------------------------------------------------------------------------

class LoginRouteArgs extends Equatable {
  const LoginRouteArgs({
    this.returnTo,
    this.fromSeatSelection = false,
    this.preFilledIdentifier,
  });

  final String? returnTo;
  final bool fromSeatSelection;
  final String? preFilledIdentifier;

  @override
  List<Object?> get props =>
      [returnTo, fromSeatSelection, preFilledIdentifier];
}

class RegisterRouteArgs extends Equatable {
  const RegisterRouteArgs({
    this.returnTo,
    this.fromSeatSelection = false,
  });

  final String? returnTo;
  final bool fromSeatSelection;

  @override
  List<Object?> get props => [returnTo, fromSeatSelection];
}

class VerifyOtpRouteArgs extends Equatable {
  const VerifyOtpRouteArgs({
    required this.identifier,
    this.purpose = 'REGISTRATION',
    this.returnTo,
    this.fromSeatSelection = false,
    this.allowImmediateResend = false,
  });

  final String identifier;
  final String purpose;
  final String? returnTo;
  final bool fromSeatSelection;
  final bool allowImmediateResend;

  @override
  List<Object?> get props => [
        identifier,
        purpose,
        returnTo,
        fromSeatSelection,
        allowImmediateResend,
      ];
}

class ForgotPasswordResetArgs extends Equatable {
  const ForgotPasswordResetArgs({
    required this.identifier,
    this.returnTo,
    this.fromSeatSelection = false,
  });

  final String identifier;
  final String? returnTo;
  final bool fromSeatSelection;

  @override
  List<Object?> get props => [identifier, returnTo, fromSeatSelection];
}

// -----------------------------------------------------------------------------
// Dependency Injection Providers
// -----------------------------------------------------------------------------

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final authLocalDataSourceProvider = Provider<AuthLocalDataSource>(
  (ref) => AuthLocalDataSourceImpl(ref.watch(tokenStorageProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
    localDataSource: ref.watch(authLocalDataSourceProvider),
  ),
);

final loginUseCaseProvider = Provider<LoginUseCase>(
  (ref) => LoginUseCase(ref.watch(authRepositoryProvider)),
);

final registerUseCaseProvider = Provider<RegisterUseCase>(
  (ref) => RegisterUseCase(ref.watch(authRepositoryProvider)),
);

final verifyOtpUseCaseProvider = Provider<VerifyOtpUseCase>(
  (ref) => VerifyOtpUseCase(ref.watch(authRepositoryProvider)),
);

final resendOtpUseCaseProvider = Provider<ResendOtpUseCase>(
  (ref) => ResendOtpUseCase(ref.watch(authRepositoryProvider)),
);

final requestPasswordResetUseCaseProvider =
    Provider<RequestPasswordResetUseCase>(
  (ref) => RequestPasswordResetUseCase(ref.watch(authRepositoryProvider)),
);

final confirmPasswordResetUseCaseProvider =
    Provider<ConfirmPasswordResetUseCase>(
  (ref) => ConfirmPasswordResetUseCase(ref.watch(authRepositoryProvider)),
);

final logoutUseCaseProvider = Provider<LogoutUseCase>(
  (ref) => LogoutUseCase(ref.watch(authRepositoryProvider)),
);

// -----------------------------------------------------------------------------
// Global Auth Session State
// -----------------------------------------------------------------------------

class AuthSessionState extends Equatable {
  const AuthSessionState({
    required this.isAuthenticated,
    this.user,
  });

  const AuthSessionState.guest()
      : isAuthenticated = false,
        user = null;

  final bool isAuthenticated;
  final AuthUser? user;

  @override
  List<Object?> get props => [isAuthenticated, user];
}

final authSessionProvider =
    NotifierProvider<AuthSessionNotifier, AuthSessionState>(
  AuthSessionNotifier.new,
);

class AuthSessionNotifier extends Notifier<AuthSessionState> {
  @override
  AuthSessionState build() {
    ref.listen<bool>(hasInitialSessionProvider, (_, next) {
      if (next && !state.isAuthenticated) {
        state = const AuthSessionState(isAuthenticated: true);
        Future.microtask(restoreStoredSession);
      } else if (!next && state.isAuthenticated) {
        state = const AuthSessionState.guest();
      }
    });

    final hasSession = ref.read(hasInitialSessionProvider);
    if (hasSession) {
      Future.microtask(restoreStoredSession);
      return const AuthSessionState(isAuthenticated: true);
    }
    return const AuthSessionState.guest();
  }

  Future<void> restoreStoredSession() async {
    if (state.user != null) return;
    final user = await ref.read(authRepositoryProvider).getStoredUser();
    if (user != null && user.isCustomerRole) {
      state = AuthSessionState(isAuthenticated: true, user: user);
    }
  }

  void setAuthenticated(AuthSession session) {
    state = AuthSessionState(isAuthenticated: true, user: session.user);
    ref.read(hasInitialSessionProvider.notifier).setAuthenticated(true);
  }

  void updateUserSummary({String? fullName, String? gender}) {
    final current = state.user;
    if (!state.isAuthenticated || current == null) return;
    state = AuthSessionState(
      isAuthenticated: true,
      user: current.copyWith(fullName: fullName, gender: gender),
    );
  }

  Future<void> logout() async {
    await ref.read(logoutUseCaseProvider).call();
    state = const AuthSessionState.guest();
    ref.read(hasInitialSessionProvider.notifier).setAuthenticated(false);
  }

  Future<void> forceClearLocalSession() async {
    await ref.read(authRepositoryProvider).clearLocalSession();
    state = const AuthSessionState.guest();
    ref.read(hasInitialSessionProvider.notifier).setAuthenticated(false);
  }
}
