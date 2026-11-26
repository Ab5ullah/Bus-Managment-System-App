import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/routes/data/models/route_model.dart';
import 'package:bus_app/features/routes/data/models/terminal_model.dart';

abstract interface class RoutesLocalDataSource {
  List<TerminalModel>? getCachedTerminals();
  Future<void> cacheTerminals(List<TerminalModel> terminals);

  List<RouteSummaryModel>? getCachedRoutes();
  Future<void> cacheRoutes(List<RouteSummaryModel> routes);
}

class RoutesLocalDataSourceImpl implements RoutesLocalDataSource {
  const RoutesLocalDataSourceImpl(this._prefs);

  final PreferencesService _prefs;

  static const _terminalsCacheKey = 'safarline_cached_terminals';
  static const _routesCacheKey = 'safarline_cached_routes';

  @override
  List<TerminalModel>? getCachedTerminals() {
    final raw = _prefs.getJsonCache(_terminalsCacheKey);
    if (raw is! List) return null;
    return raw
        .whereType<Map<String, dynamic>>()
        .map(TerminalModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> cacheTerminals(List<TerminalModel> terminals) {
    return _prefs.setJsonCache(
      _terminalsCacheKey,
      terminals.map((e) => e.toJson()).toList(growable: false),
    );
  }

  @override
  List<RouteSummaryModel>? getCachedRoutes() {
    final raw = _prefs.getJsonCache(_routesCacheKey);
    if (raw is! List) return null;
    return raw
        .whereType<Map<String, dynamic>>()
        .map(RouteSummaryModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> cacheRoutes(List<RouteSummaryModel> routes) {
    return _prefs.setJsonCache(
      _routesCacheKey,
      routes.map((e) => e.toJson()).toList(growable: false),
    );
  }
}
