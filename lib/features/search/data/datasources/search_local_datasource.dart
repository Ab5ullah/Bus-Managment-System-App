import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/search/data/models/popular_route_model.dart';
import 'package:bus_app/features/search/data/models/trip_summary_model.dart';

abstract interface class SearchLocalDataSource {
  List<PopularRouteModel>? getCachedPopularRoutes();
  Future<void> cachePopularRoutes(List<PopularRouteModel> routes);

  TripSearchPageModel? getCachedSearchResults(String cacheKey);
  Future<void> cacheSearchResults(String cacheKey, TripSearchPageModel page);

  List<String> getRecentLocations();
  Future<void> addRecentLocation(String value);
}

class SearchLocalDataSourceImpl implements SearchLocalDataSource {
  const SearchLocalDataSourceImpl(this._prefs);

  final PreferencesService _prefs;

  static const _searchCachePrefix = 'safarline_cached_trips_';

  @override
  List<PopularRouteModel>? getCachedPopularRoutes() {
    final raw = _prefs.getJsonCache(AppConstants.prefKeyCachedPopularRoutes);
    if (raw is! List) return null;
    return raw
        .whereType<Map<String, dynamic>>()
        .map(PopularRouteModel.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> cachePopularRoutes(List<PopularRouteModel> routes) {
    return _prefs.setJsonCache(
      AppConstants.prefKeyCachedPopularRoutes,
      routes.map((e) => e.toJson()).toList(growable: false),
    );
  }

  @override
  TripSearchPageModel? getCachedSearchResults(String cacheKey) {
    final raw = _prefs.getJsonCache('$_searchCachePrefix$cacheKey');
    if (raw is! Map<String, dynamic>) return null;
    return TripSearchPageModel.fromJson(
      raw,
      requestedPage: 1,
      pageSize: AppConstants.defaultPageSize,
    );
  }

  @override
  Future<void> cacheSearchResults(String cacheKey, TripSearchPageModel page) {
    return _prefs.setJsonCache(
      '$_searchCachePrefix$cacheKey',
      {
        'trips': page.trips
            .whereType<TripSummaryModel>()
            .map((e) => e.toJson())
            .toList(growable: false),
        'total_results': page.totalResults,
      },
    );
  }

  @override
  List<String> getRecentLocations() => _prefs.getRecentLocations();

  @override
  Future<void> addRecentLocation(String value) =>
      _prefs.addRecentLocation(value);
}
