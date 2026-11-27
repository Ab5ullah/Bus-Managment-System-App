import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';
import 'package:bus_app/features/cancellations/domain/repositories/cancellations_repository.dart';

class GetCancellationPoliciesUseCase {
  const GetCancellationPoliciesUseCase(this._repository);
  final CancellationsRepository _repository;

  Future<Result<List<CancellationPolicyTier>>> call() {
    return _repository.getPolicies();
  }
}

class EstimateRefundUseCase {
  const EstimateRefundUseCase(this._repository);
  final CancellationsRepository _repository;

  Future<Result<RefundEstimate>> call({
    required String pnr,
    List<String> seatIds = const [],
  }) {
    return _repository.estimateRefund(pnr: pnr, seatIds: seatIds);
  }
}

class CancelWholeBookingUseCase {
  const CancelWholeBookingUseCase(this._repository);
  final CancellationsRepository _repository;

  Future<Result<CancellationResult>> call({
    required String pnr,
    String reason = '',
  }) {
    return _repository.cancelBooking(pnr: pnr, reason: reason);
  }
}

class CancelSelectedSeatsUseCase {
  const CancelSelectedSeatsUseCase(this._repository);
  final CancellationsRepository _repository;

  Future<Result<CancellationResult>> call({
    required String pnr,
    required List<String> seatIds,
    String reason = '',
  }) {
    return _repository.cancelSeats(pnr: pnr, seatIds: seatIds, reason: reason);
  }
}

class GetRefundHistoryUseCase {
  const GetRefundHistoryUseCase(this._repository);
  final CancellationsRepository _repository;

  Future<Result<List<RefundRecord>>> call(String pnr) {
    return _repository.getRefundHistory(pnr);
  }
}
