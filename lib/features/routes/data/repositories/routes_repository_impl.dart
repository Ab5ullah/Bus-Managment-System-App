import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/routes/data/datasources/routes_local_datasource.dart';
import 'package:bus_app/features/routes/data/datasources/routes_remote_datasource.dart';
import 'package:bus_app/features/routes/domain/entities/route_detail.dart';
import 'package:bus_app/features/routes/domain/entities/route_summary.dart';
import 'package:bus_app/features/routes/domain/entities/terminal.dart';
import 'package:bus_app/features/routes/domain/repositories/routes_repository.dart';

class RoutesRepositoryImpl implements RoutesRepository {
  const RoutesRepositoryImpl({
    required RoutesRemoteDataSource remoteDataSource,
    required RoutesLocalDataSource localDataSource,
  })  : _remote = remoteDataSource,
        _local = localDataSource;

  final RoutesRemoteDataSource _remote;
  final RoutesLocalDataSource _local;

  @override
  Future<Result<List<Terminal>>> getTerminals({
    int page = 1,
    int pageSize = 50,
    String? search,
  }) async {
    try {
      final list = await _remote.getTerminals(
        page: page,
        pageSize: pageSize,
        search: search,
      );
      if (page == 1 && (search == null || search.trim().isEmpty)) {
        await _local.cacheTerminals(list);
      }
      return Result.success(list);
    } on AppException catch (e) {
      if (e is NetworkException) {
        final cached = _local.getCachedTerminals();
        if (cached != null) {
          return Result.success(_filterTerminals(cached, search));
        }
      }
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<List<RouteSummary>>> getRoutes({
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final list = await _remote.getRoutes(page: page, pageSize: pageSize);
      if (page == 1) {
        await _local.cacheRoutes(list);
      }
      return Result.success(list);
    } on AppException catch (e) {
      if (e is NetworkException) {
        final cached = _local.getCachedRoutes();
        if (cached != null) {
          return Result.success(cached);
        }
      }
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<RouteDetail>> getRouteDetail(String routeId) async {
    try {
      final detail = await _remote.getRouteDetail(routeId);
      return Result.success(detail);
    } on AppException catch (e) {
      return Result.failure(Failure.fromException(e));
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  static List<Terminal> _filterTerminals(
    List<Terminal> list,
    String? search,
  ) {
    final q = search?.trim().toLowerCase() ?? '';
    if (q.isEmpty) return list;
    return list
        .where(
          (t) =>
              t.name.toLowerCase().contains(q) ||
              t.code.toLowerCase().contains(q) ||
              t.city.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }
}
