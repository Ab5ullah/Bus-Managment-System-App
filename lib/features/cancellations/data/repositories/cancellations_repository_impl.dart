import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/cancellations/data/datasources/cancellations_remote_datasource.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';
import 'package:bus_app/features/cancellations/domain/repositories/cancellations_repository.dart';

class CancellationsRepositoryImpl implements CancellationsRepository {
  CancellationsRepositoryImpl(this._remote);

  final CancellationsRemoteDataSource _remote;

  @override
  Future<Result<List<CancellationPolicyTier>>> getPolicies() async {
    try {
      final policies = await _remote.getPolicies();
      return Result.success(policies);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<RefundEstimate>> estimateRefund({
    required String pnr,
    List<String> seatIds = const [],
  }) async {
    try {
      final estimate =
          await _remote.estimateRefund(pnr: pnr, seatIds: seatIds);
      return Result.success(estimate);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<CancellationResult>> cancelBooking({
    required String pnr,
    String reason = '',
  }) async {
    try {
      final result = await _remote.cancelBooking(pnr: pnr, reason: reason);
      return Result.success(result);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<CancellationResult>> cancelSeats({
    required String pnr,
    required List<String> seatIds,
    String reason = '',
  }) async {
    try {
      final result = await _remote.cancelSeats(
        pnr: pnr,
        seatIds: seatIds,
        reason: reason,
      );
      return Result.success(result);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<List<RefundRecord>>> getRefundHistory(String pnr) async {
    try {
      final history = await _remote.getRefundHistory(pnr);
      return Result.success(history);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }
}
