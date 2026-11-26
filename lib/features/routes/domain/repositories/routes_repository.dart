import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/routes/domain/entities/route_detail.dart';
import 'package:bus_app/features/routes/domain/entities/route_summary.dart';
import 'package:bus_app/features/routes/domain/entities/terminal.dart';

abstract interface class RoutesRepository {
  Future<Result<List<Terminal>>> getTerminals({
    int page = 1,
    int pageSize = 50,
    String? search,
  });

  Future<Result<List<RouteSummary>>> getRoutes({
    int page = 1,
    int pageSize = 50,
  });

  Future<Result<RouteDetail>> getRouteDetail(String routeId);
}
