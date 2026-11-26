import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/routes/domain/entities/route_detail.dart';
import 'package:bus_app/features/routes/domain/entities/route_summary.dart';
import 'package:bus_app/features/routes/domain/entities/terminal.dart';
import 'package:bus_app/features/routes/domain/repositories/routes_repository.dart';

class GetTerminalsUseCase {
  const GetTerminalsUseCase(this._repository);

  final RoutesRepository _repository;

  Future<Result<List<Terminal>>> call({
    int page = 1,
    int pageSize = 50,
    String? search,
  }) =>
      _repository.getTerminals(page: page, pageSize: pageSize, search: search);
}

class GetRoutesUseCase {
  const GetRoutesUseCase(this._repository);

  final RoutesRepository _repository;

  Future<Result<List<RouteSummary>>> call({
    int page = 1,
    int pageSize = 50,
  }) =>
      _repository.getRoutes(page: page, pageSize: pageSize);
}

class GetRouteDetailUseCase {
  const GetRouteDetailUseCase(this._repository);

  final RoutesRepository _repository;

  Future<Result<RouteDetail>> call(String routeId) =>
      _repository.getRouteDetail(routeId);
}
