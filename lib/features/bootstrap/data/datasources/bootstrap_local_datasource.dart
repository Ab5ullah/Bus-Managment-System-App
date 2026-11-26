import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/core/storage/token_storage.dart';
import 'package:bus_app/features/bootstrap/data/models/app_config_model.dart';

abstract interface class BootstrapLocalDataSource {
  AppConfigModel? getCachedConfig();
  Future<void> saveCachedConfig(AppConfigModel config);
  bool hasSeenOnboarding();
  Future<void> setOnboardingSeen();
  Future<String?> getRefreshToken();
  Future<void> saveTokens({required String access, required String refresh});
  Future<void> clearTokens();
}

class BootstrapLocalDataSourceImpl implements BootstrapLocalDataSource {
  const BootstrapLocalDataSourceImpl({
    required PreferencesService preferencesService,
    required this._tokenStorage,
  }) : _prefs = preferencesService;

  final PreferencesService _prefs;
  final TokenStorage _tokenStorage;

  @override
  AppConfigModel? getCachedConfig() {
    final json = _prefs.getCachedAppConfig();
    if (json == null) return null;
    return AppConfigModel.fromJson(json);
  }

  @override
  Future<void> saveCachedConfig(AppConfigModel config) {
    return _prefs.saveCachedAppConfig(config.toJson());
  }

  @override
  bool hasSeenOnboarding() => _prefs.hasSeenOnboarding();

  @override
  Future<void> setOnboardingSeen() => _prefs.setOnboardingSeen(true);

  @override
  Future<String?> getRefreshToken() => _tokenStorage.getRefreshToken();

  @override
  Future<void> saveTokens({required String access, required String refresh}) {
    return _tokenStorage.saveTokens(
      accessToken: access,
      refreshToken: refresh,
    );
  }

  @override
  Future<void> clearTokens() => _tokenStorage.clearAll();
}
