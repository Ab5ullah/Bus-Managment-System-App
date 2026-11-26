import 'package:flutter_test/flutter_test.dart';
import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/features/bootstrap/data/datasources/bootstrap_local_datasource.dart';
import 'package:bus_app/features/bootstrap/data/datasources/bootstrap_remote_datasource.dart';
import 'package:bus_app/features/bootstrap/data/models/app_config_model.dart';
import 'package:bus_app/features/bootstrap/data/repositories/bootstrap_repository_impl.dart';
import 'package:bus_app/features/bootstrap/domain/entities/bootstrap_outcome.dart';

class _FakeRemoteDataSource implements BootstrapRemoteDataSource {
  AppConfigModel? configResult;
  Object? configError;
  ({String access, String refresh})? refreshResult;

  @override
  Future<AppConfigModel> fetchAppConfig() async {
    if (configError != null) throw configError!;
    return configResult!;
  }

  @override
  Future<({String access, String refresh})?> refreshTokens(
    String refreshToken,
  ) async {
    return refreshResult;
  }
}

class _FakeLocalDataSource implements BootstrapLocalDataSource {
  AppConfigModel? cachedConfig;
  bool onboardingSeen = false;
  String? refreshToken;
  bool tokensCleared = false;
  String? savedAccess;
  String? savedRefresh;

  @override
  AppConfigModel? getCachedConfig() => cachedConfig;

  @override
  Future<void> saveCachedConfig(AppConfigModel config) async {
    cachedConfig = config;
  }

  @override
  bool hasSeenOnboarding() => onboardingSeen;

  @override
  Future<void> setOnboardingSeen() async {
    onboardingSeen = true;
  }

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> saveTokens({
    required String access,
    required String refresh,
  }) async {
    savedAccess = access;
    savedRefresh = refresh;
  }

  @override
  Future<void> clearTokens() async {
    tokensCleared = true;
    refreshToken = null;
  }
}

AppConfigModel _sampleConfig({
  String minVersion = '1.0.0',
  bool maintenance = false,
}) {
  return AppConfigModel(
    minSupportedAppVersion: minVersion,
    maxSeatsPerBooking: 6,
    seatLockDurationMinutes: 10,
    taxRatePercentage: 5,
    serviceFeeFixed: 50,
    cnicRequired: true,
    supportedPaymentGateways: const ['STRIPE'],
    currency: 'PKR',
    maintenanceMode: maintenance,
  );
}

void main() {
  late _FakeRemoteDataSource remote;
  late _FakeLocalDataSource local;
  late BootstrapRepositoryImpl repo;

  setUp(() {
    remote = _FakeRemoteDataSource();
    local = _FakeLocalDataSource();
    repo = BootstrapRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
    );
  });

  test('routes first-run user to onboarding when config loads', () async {
    remote.configResult = _sampleConfig();
    local.onboardingSeen = false;

    final result = await repo.initialize(currentAppVersion: '1.0.0');
    final outcome = result.dataOrNull!;

    expect(outcome.destination, BootstrapDestination.onboarding);
    expect(outcome.isAuthenticated, isFalse);
    expect(local.cachedConfig, isNotNull);
  });

  test('routes to updateRequired when app version is below min supported',
      () async {
    remote.configResult = _sampleConfig(minVersion: '2.0.0');

    final result = await repo.initialize(currentAppVersion: '1.0.0');
    expect(result.dataOrNull!.destination, BootstrapDestination.updateRequired);
  });

  test('routes to maintenance when maintenance_mode is true', () async {
    remote.configResult = _sampleConfig(maintenance: true);

    final result = await repo.initialize(currentAppVersion: '1.0.0');
    expect(result.dataOrNull!.destination, BootstrapDestination.maintenance);
  });

  test('falls back to cached config when offline and marks user authenticated on valid refresh',
      () async {
    remote.configError = const NetworkException();
    local.cachedConfig = _sampleConfig();
    local.onboardingSeen = true;
    local.refreshToken = 'old-refresh';
    remote.refreshResult = (access: 'new-access', refresh: 'new-refresh');

    final result = await repo.initialize(currentAppVersion: '1.0.0');
    final outcome = result.dataOrNull!;

    expect(outcome.destination, BootstrapDestination.home);
    expect(outcome.isAuthenticated, isTrue);
    expect(local.savedAccess, 'new-access');
    expect(local.savedRefresh, 'new-refresh');
  });

  test('clears tokens and continues as guest when silent refresh fails',
      () async {
    remote.configResult = _sampleConfig();
    local.onboardingSeen = true;
    local.refreshToken = 'expired-refresh';
    remote.refreshResult = null;

    final result = await repo.initialize(currentAppVersion: '1.0.0');
    final outcome = result.dataOrNull!;

    expect(outcome.destination, BootstrapDestination.home);
    expect(outcome.isAuthenticated, isFalse);
    expect(local.tokensCleared, isTrue);
  });

  test('returns failure when remote fails and no cached config exists',
      () async {
    remote.configError = const NetworkException();
    local.cachedConfig = null;

    final result = await repo.initialize(currentAppVersion: '1.0.0');
    expect(result.isFailure, isTrue);
    expect(result.failureOrNull, isA<NetworkFailure>());
  });
}
