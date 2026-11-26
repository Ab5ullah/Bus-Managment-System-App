import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/domain/entities/popular_route.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';

abstract interface class SearchRepository {
  Future<Result<List<PopularRoute>>> getPopularRoutes();

  Future<Result<TripSearchPage>> searchTrips(SearchTripsQuery query);

  Future<Result<ActiveLockSummary?>> getActiveLock();

  List<String> getRecentLocations();

  Future<void> addRecentLocation(String label);
}
