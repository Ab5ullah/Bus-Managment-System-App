import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/features/cancellations/data/datasources/cancellations_remote_datasource.dart';
import 'package:bus_app/features/cancellations/data/repositories/cancellations_repository_impl.dart';
import 'package:bus_app/features/cancellations/domain/repositories/cancellations_repository.dart';
import 'package:bus_app/features/cancellations/domain/usecases/cancellations_usecases.dart';

// -----------------------------------------------------------------------------
// Dependency Injection Providers
// -----------------------------------------------------------------------------

final cancellationsRemoteDataSourceProvider =
    Provider<CancellationsRemoteDataSource>(
  (ref) => CancellationsRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final cancellationsRepositoryProvider = Provider<CancellationsRepository>(
  (ref) => CancellationsRepositoryImpl(
    ref.watch(cancellationsRemoteDataSourceProvider),
  ),
);

final getCancellationPoliciesUseCaseProvider =
    Provider<GetCancellationPoliciesUseCase>(
  (ref) =>
      GetCancellationPoliciesUseCase(ref.watch(cancellationsRepositoryProvider)),
);

final estimateRefundUseCaseProvider = Provider<EstimateRefundUseCase>(
  (ref) => EstimateRefundUseCase(ref.watch(cancellationsRepositoryProvider)),
);

final cancelWholeBookingUseCaseProvider = Provider<CancelWholeBookingUseCase>(
  (ref) => CancelWholeBookingUseCase(ref.watch(cancellationsRepositoryProvider)),
);

final cancelSelectedSeatsUseCaseProvider = Provider<CancelSelectedSeatsUseCase>(
  (ref) =>
      CancelSelectedSeatsUseCase(ref.watch(cancellationsRepositoryProvider)),
);

final getRefundHistoryUseCaseProvider = Provider<GetRefundHistoryUseCase>(
  (ref) => GetRefundHistoryUseCase(ref.watch(cancellationsRepositoryProvider)),
);
