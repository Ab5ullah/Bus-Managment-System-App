import 'package:bus_app/core/config/app_config.dart';
import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/bootstrap/data/datasources/bootstrap_local_datasource.dart';
import 'package:bus_app/features/bootstrap/data/datasources/bootstrap_remote_datasource.dart';
import 'package:bus_app/features/bootstrap/domain/entities/bootstrap_outcome.dart';
import 'package:bus_app/features/bootstrap/domain/repositories/bootstrap_repository.dart';

class BootstrapRepositoryImpl implements BootstrapRepository {
  const BootstrapRepositoryImpl({
    required BootstrapRemoteDataSource remoteDataSource,
    required BootstrapLocalDataSource localDataSource,
  })  : _remote = remoteDataSource,
        _local = localDataSource;

  final BootstrapRemoteDataSource _remote;
  final BootstrapLocalDataSource _local;

  @override
  Future<Result<BootstrapOutcome>> initialize({
    required String currentAppVersion,
  }) async {
    AppConfig? config;

    try {
      final remoteConfig = await _remote.fetchAppConfig();
      await _local.saveCachedConfig(remoteConfig);
      config = remoteConfig;
    } on AppException catch (e) {
      // Spec SCR-001: If config fetch fails, use cached last-known config if
      // present and continue; if none, return failure to show GC-07 Try Again.
      final cached = _local.getCachedConfig();
      if (cached == null) {
        return Result.failure(Failure.fromException(e));
      }
      config = cached;
    } catch (e) {
      final cached = _local.getCachedConfig();
      if (cached == null) {
        return Result.failure(Failure.fromException(e));
      }
      config = cached;
    }

    if (config.maintenanceMode) {
      return Result.success(
        BootstrapOutcome(
          destination: BootstrapDestination.maintenance,
          config: config,
          isAuthenticated: false,
        ),
      );
    }

    if (config.isUpdateRequired(currentAppVersion)) {
      return Result.success(
        BootstrapOutcome(
          destination: BootstrapDestination.updateRequired,
          config: config,
          isAuthenticated: false,
        ),
      );
    }

    // Step 4: Silent refresh check if a refresh token exists; on failure clear
    // tokens and continue as Guest with no error shown.
    var isAuthenticated = false;
    final refreshToken = await _local.getRefreshToken();
    if (refreshToken != null && refreshToken.isNotEmpty) {
      final refreshed = await _remote.refreshTokens(refreshToken);
      if (refreshed != null) {
        await _local.saveTokens(
          access: refreshed.access,
          refresh: refreshed.refresh,
        );
        isAuthenticated = true;
      } else {
        await _local.clearTokens();
      }
    }

    final destination = _local.hasSeenOnboarding()
        ? BootstrapDestination.home
        : BootstrapDestination.onboarding;

    return Result.success(
      BootstrapOutcome(
        destination: destination,
        config: config,
        isAuthenticated: isAuthenticated,
      ),
    );
  }

  @override
  Future<void> completeOnboarding() => _local.setOnboardingSeen();

  @override
  AppConfig getCachedOrDefaultConfig() =>
      _local.getCachedConfig() ?? AppConfig.defaults;
}
