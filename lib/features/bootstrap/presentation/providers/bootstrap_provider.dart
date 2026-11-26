import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:bus_app/core/config/app_config.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/core/storage/token_storage.dart';
import 'package:bus_app/features/bootstrap/data/datasources/bootstrap_local_datasource.dart';
import 'package:bus_app/features/bootstrap/data/datasources/bootstrap_remote_datasource.dart';
import 'package:bus_app/features/bootstrap/data/repositories/bootstrap_repository_impl.dart';
import 'package:bus_app/features/bootstrap/domain/entities/bootstrap_outcome.dart';
import 'package:bus_app/features/bootstrap/domain/repositories/bootstrap_repository.dart';
import 'package:bus_app/features/bootstrap/domain/usecases/initialize_app_usecase.dart';

final bootstrapRemoteDataSourceProvider =
    Provider<BootstrapRemoteDataSource>(
  (ref) => BootstrapRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final bootstrapLocalDataSourceProvider =
    Provider<BootstrapLocalDataSource>(
  (ref) => BootstrapLocalDataSourceImpl(
    preferencesService: ref.watch(preferencesServiceProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  ),
);

final bootstrapRepositoryProvider = Provider<BootstrapRepository>(
  (ref) => BootstrapRepositoryImpl(
    remoteDataSource: ref.watch(bootstrapRemoteDataSourceProvider),
    localDataSource: ref.watch(bootstrapLocalDataSourceProvider),
  ),
);

final initializeAppUseCaseProvider = Provider<InitializeAppUseCase>(
  (ref) => InitializeAppUseCase(ref.watch(bootstrapRepositoryProvider)),
);

/// Current app semantic version; overridable in tests.
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return info.version.isEmpty ? '1.0.0' : info.version;
  } catch (_) {
    return '1.0.0';
  }
});

/// Holds the active [AppConfig] loaded during bootstrap (defaults/cached until fetched).
final appConfigProvider =
    NotifierProvider<AppConfigNotifier, AppConfig>(AppConfigNotifier.new);

class AppConfigNotifier extends Notifier<AppConfig> {
  @override
  AppConfig build() {
    return ref.read(bootstrapRepositoryProvider).getCachedOrDefaultConfig();
  }

  void update(AppConfig config) {
    state = config;
  }
}

/// Tracks whether a valid authenticated customer session was confirmed during
/// launch (expanded by Module 2 AuthNotifier).
final hasInitialSessionProvider =
    NotifierProvider<HasInitialSessionNotifier, bool>(
  HasInitialSessionNotifier.new,
);

class HasInitialSessionNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setAuthenticated(bool value) {
    state = value;
  }
}

/// Runs app bootstrap initialization and emits [BootstrapOutcome] for Splash.
final bootstrapControllerProvider =
    AsyncNotifierProvider<BootstrapController, BootstrapOutcome>(
  BootstrapController.new,
);

class BootstrapController extends AsyncNotifier<BootstrapOutcome> {
  @override
  Future<BootstrapOutcome> build() => _runInitialization();

  Future<BootstrapOutcome> _runInitialization() async {
    final version = await ref.read(appVersionProvider.future);
    final result = await ref
        .read(initializeAppUseCaseProvider)
        .call(currentAppVersion: version);

    return result.when(
      success: (outcome) {
        ref.read(appConfigProvider.notifier).update(outcome.config);
        ref
            .read(hasInitialSessionProvider.notifier)
            .setAuthenticated(outcome.isAuthenticated);
        return outcome;
      },
      failure: (failure) {
        final l10n = AppLocalizations(ref.read(localeProvider));
        final resolved = failure.message.isEmpty &&
                (failure.statusCode == 400 || (failure.statusCode ?? 0) >= 500)
            ? l10n.errorConfigLoad
            : ErrorMessageMapper.resolve(failure, l10n);
        throw BootstrapFailureException(resolved);
      },
    );
  }

  Future<void> retry() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_runInitialization);
  }
}

class BootstrapFailureException implements Exception {
  const BootstrapFailureException(this.message);
  final String message;

  @override
  String toString() => message;
}
