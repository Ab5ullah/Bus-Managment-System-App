import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/search/data/datasources/search_local_datasource.dart';
import 'package:bus_app/features/search/data/datasources/search_remote_datasource.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/domain/entities/popular_route.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/domain/repositories/search_repository.dart';

class SearchRepositoryImpl implements SearchRepository {
  const SearchRepositoryImpl({
    required SearchRemoteDataSource remoteDataSource,
    required SearchLocalDataSource localDataSource,
  })  : _remote = remoteDataSource,
        _local = localDataSource;

  final SearchRemoteDataSource _remote;
  final SearchLocalDataSource _local;

  @override
  Future<Result<List<PopularRoute>>> getPopularRoutes() async {
    try {
      final routes = await _remote.getPopularRoutes();
      await _local.cachePopularRoutes(routes);
      return Result.success(routes);
    } on AppException catch (e) {
      if (e is NetworkException) {
        final cached = _local.getCachedPopularRoutes();
        if (cached != null) return Result.success(cached);
      }
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<TripSearchPage>> searchTrips(SearchTripsQuery query) async {
    final cacheKey =
        '${query.origin.toLowerCase()}_${query.destination.toLowerCase()}_${query.date?.toIso8601String() ?? 'any'}';
    try {
      final page = await _remote.searchTrips(query);
      if (query.page == 1 && !query.hasActiveFilters) {
        await _local.cacheSearchResults(cacheKey, page);
      }
      return Result.success(page);
    } on AppException catch (e) {
      if (e is NetworkException && query.page == 1) {
        final cached = _local.getCachedSearchResults(cacheKey);
        if (cached != null) return Result.success(cached);
      }
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<ActiveLockSummary?>> getActiveLock() async {
    try {
      final lock = await _remote.getActiveLock();
      return Result.success(lock);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  List<String> getRecentLocations() => _local.getRecentLocations();

  @override
  Future<void> addRecentLocation(String label) =>
      _local.addRecentLocation(label);
}
