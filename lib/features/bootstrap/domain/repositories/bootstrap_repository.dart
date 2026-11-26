import 'package:bus_app/core/config/app_config.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/bootstrap/domain/entities/bootstrap_outcome.dart';

abstract interface class BootstrapRepository {
  /// Fetches remote config (falling back to cached config when offline/failed),
  /// verifies app version & maintenance state, silently refreshes existing
  /// session tokens if present, and decides the initial route destination.
  Future<Result<BootstrapOutcome>> initialize({
    required String currentAppVersion,
  });

  /// Marks onboarding as seen in persistent storage.
  Future<void> completeOnboarding();

  /// Returns the latest cached or default [AppConfig].
  AppConfig getCachedOrDefaultConfig();
}
