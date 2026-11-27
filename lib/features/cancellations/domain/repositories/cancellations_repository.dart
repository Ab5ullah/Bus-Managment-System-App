import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';

abstract interface class CancellationsRepository {
  Future<Result<List<CancellationPolicyTier>>> getPolicies();

  Future<Result<RefundEstimate>> estimateRefund({
    required String pnr,
    List<String> seatIds = const [],
  });

  Future<Result<CancellationResult>> cancelBooking({
    required String pnr,
    String reason = '',
  });

  Future<Result<CancellationResult>> cancelSeats({
    required String pnr,
    required List<String> seatIds,
    String reason = '',
  });

  Future<Result<List<RefundRecord>>> getRefundHistory(String pnr);
}
