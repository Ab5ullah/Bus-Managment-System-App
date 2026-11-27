import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/routes/data/datasources/routes_local_datasource.dart';
import 'package:bus_app/features/routes/data/datasources/routes_remote_datasource.dart';
import 'package:bus_app/features/routes/data/repositories/routes_repository_impl.dart';
import 'package:bus_app/features/routes/domain/entities/route_detail.dart';
import 'package:bus_app/features/routes/domain/entities/route_summary.dart';
import 'package:bus_app/features/routes/domain/entities/terminal.dart';
import 'package:bus_app/features/routes/domain/repositories/routes_repository.dart';
import 'package:bus_app/features/routes/domain/usecases/routes_usecases.dart';

final routesRemoteDataSourceProvider = Provider<RoutesRemoteDataSource>(
  (ref) => RoutesRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final routesLocalDataSourceProvider = Provider<RoutesLocalDataSource>(
  (ref) => RoutesLocalDataSourceImpl(ref.watch(preferencesServiceProvider)),
);

final routesRepositoryProvider = Provider<RoutesRepository>(
  (ref) => RoutesRepositoryImpl(
    remoteDataSource: ref.watch(routesRemoteDataSourceProvider),
    localDataSource: ref.watch(routesLocalDataSourceProvider),
  ),
);

final getTerminalsUseCaseProvider = Provider<GetTerminalsUseCase>(
  (ref) => GetTerminalsUseCase(ref.watch(routesRepositoryProvider)),
);

final getRoutesUseCaseProvider = Provider<GetRoutesUseCase>(
  (ref) => GetRoutesUseCase(ref.watch(routesRepositoryProvider)),
);

final getRouteDetailUseCaseProvider = Provider<GetRouteDetailUseCase>(
  (ref) => GetRouteDetailUseCase(ref.watch(routesRepositoryProvider)),
);

final routesListProvider =
    AsyncNotifierProvider<RoutesListNotifier, List<RouteSummary>>(
  RoutesListNotifier.new,
);

class RoutesListNotifier extends AsyncNotifier<List<RouteSummary>> {
  @override
  Future<List<RouteSummary>> build() {
    ref.listen<bool>(isOnlineProvider, (prev, next) {
      if (prev == false && next == true) {
        Future.microtask(refresh);
      }
    });
    return _fetch();
  }

  Future<List<RouteSummary>> _fetch() async {
    final res = await ref.read(getRoutesUseCaseProvider).call();
    return res.when(
      success: (list) => list,
      failure: (f) {
        final l10n = AppLocalizations(ref.read(localeProvider));
        throw Exception(ErrorMessageMapper.resolve(f, l10n));
      },
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }
}

final terminalsListProvider =
    AsyncNotifierProvider<TerminalsListNotifier, List<Terminal>>(
  TerminalsListNotifier.new,
);

class TerminalsListNotifier extends AsyncNotifier<List<Terminal>> {
  @override
  Future<List<Terminal>> build() => _fetch();

  Future<List<Terminal>> _fetch([String? search]) async {
    final res = await ref
        .read(getTerminalsUseCaseProvider)
        .call(page: 1, pageSize: 100, search: search);
    return res.when(
      success: (list) => list,
      failure: (f) {
        final l10n = AppLocalizations(ref.read(localeProvider));
        throw Exception(ErrorMessageMapper.resolve(f, l10n));
      },
    );
  }

  Future<void> refresh([String? search]) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(search));
  }
}

final routeDetailProvider =
    FutureProvider.family<RouteDetail, String>((ref, routeId) async {
  final res = await ref.read(getRouteDetailUseCaseProvider).call(routeId);
  return res.when(
    success: (detail) => detail,
    failure: (f) {
      final l10n = AppLocalizations(ref.read(localeProvider));
      throw Exception(ErrorMessageMapper.resolve(f, l10n));
    },
  );
});
