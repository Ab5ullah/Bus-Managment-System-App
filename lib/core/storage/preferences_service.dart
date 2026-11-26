import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bus_app/core/constants/app_constants.dart';

/// Non-sensitive persistent settings and read-cache storage backed by
/// [SharedPreferences].
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  // Locale & Theme
  String? getLocaleCode() => _prefs.getString(AppConstants.prefKeyLocale);
  Future<void> setLocaleCode(String code) =>
      _prefs.setString(AppConstants.prefKeyLocale, code);

  String? getThemeMode() => _prefs.getString(AppConstants.prefKeyThemeMode);
  Future<void> setThemeMode(String mode) =>
      _prefs.setString(AppConstants.prefKeyThemeMode, mode);

  // Onboarding
  bool hasSeenOnboarding() =>
      _prefs.getBool(AppConstants.prefKeyOnboardingSeen) ?? false;
  Future<void> setOnboardingSeen([bool seen = true]) =>
      _prefs.setBool(AppConstants.prefKeyOnboardingSeen, seen);

  // Cached App Config
  Map<String, dynamic>? getCachedAppConfig() {
    final raw = _prefs.getString(AppConstants.prefKeyCachedAppConfig);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCachedAppConfig(Map<String, dynamic> json) =>
      _prefs.setString(AppConstants.prefKeyCachedAppConfig, jsonEncode(json));

  // Recent Location Searches (max 5)
  List<String> getRecentLocations() =>
      _prefs.getStringList(AppConstants.prefKeyRecentLocations) ?? const [];

  Future<void> addRecentLocation(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    final current = List<String>.from(getRecentLocations())
      ..removeWhere((item) => item.toLowerCase() == trimmed.toLowerCase())
      ..insert(0, trimmed);
    if (current.length > AppConstants.maxRecentLocations) {
      current.removeRange(AppConstants.maxRecentLocations, current.length);
    }
    await _prefs.setStringList(AppConstants.prefKeyRecentLocations, current);
  }

  // Wizard state snapshot
  String? getWizardStateJson() =>
      _prefs.getString(AppConstants.prefKeyWizardState);

  Future<void> saveWizardStateJson(String json) =>
      _prefs.setString(AppConstants.prefKeyWizardState, json);

  Future<void> clearWizardState() =>
      _prefs.remove(AppConstants.prefKeyWizardState);

  // Generic JSON cache helpers for offline read resilience
  Future<void> setJsonCache(String key, Object value) =>
      _prefs.setString(key, jsonEncode(value));

  dynamic getJsonCache(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }
}

/// Must be overridden in `ProviderScope` at app startup (`main.dart`).
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope.',
  );
});

final preferencesServiceProvider = Provider<PreferencesService>(
  (ref) => PreferencesService(ref.watch(sharedPreferencesProvider)),
);
