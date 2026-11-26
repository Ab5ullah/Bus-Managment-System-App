import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/domain/entities/popular_route.dart';
import 'package:bus_app/features/search/domain/entities/trip_summary.dart';
import 'package:bus_app/features/search/domain/repositories/search_repository.dart';

class GetPopularRoutesUseCase {
  const GetPopularRoutesUseCase(this._repository);

  final SearchRepository _repository;

  Future<Result<List<PopularRoute>>> call() => _repository.getPopularRoutes();
}

class SearchTripsUseCase {
  const SearchTripsUseCase(this._repository);

  final SearchRepository _repository;

  Future<Result<TripSearchPage>> call(SearchTripsQuery query) =>
      _repository.searchTrips(query);
}

class GetActiveLockUseCase {
  const GetActiveLockUseCase(this._repository);

  final SearchRepository _repository;

  Future<Result<ActiveLockSummary?>> call() => _repository.getActiveLock();
}
