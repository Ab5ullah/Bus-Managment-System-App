import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/payment/data/datasources/payment_local_datasource.dart';
import 'package:bus_app/features/payment/data/datasources/payment_remote_datasource.dart';
import 'package:bus_app/features/payment/domain/entities/payment_entities.dart';
import 'package:bus_app/features/payment/domain/repositories/payment_repository.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  PaymentRepositoryImpl(this._remote, this._local);

  final PaymentRemoteDataSource _remote;
  final PaymentLocalDataSource _local;

  @override
  Future<Result<PaymentInitiation>> initiatePayment({
    required String pnr,
  }) async {
    try {
      final result = await _remote.initiatePayment(pnr: pnr);
      await _local.savePendingCheckout(
        pnr: result.pnr.isNotEmpty ? result.pnr : pnr,
        sessionId: result.sessionId,
      );
      return Result.success(result);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<PaymentVerification>> verifyStripeSession({
    required String sessionId,
    String? pnr,
  }) async {
    try {
      final result = await _remote.verifyStripeSession(
        sessionId: sessionId,
        pnr: pnr,
      );
      return Result.success(result);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<PaymentVerification>> confirmMockPayment({
    required String pnr,
    String status = 'SUCCESS',
  }) async {
    try {
      final result = await _remote.confirmMockPayment(pnr: pnr, status: status);
      return Result.success(result);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<BookingPaymentSnapshot>> getBookingStatus(String pnr) async {
    try {
      final result = await _remote.getBookingStatus(pnr);
      return Result.success(result);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<List<PaymentRecord>>> getPaymentsByBooking(String pnr) async {
    try {
      final result = await _remote.getPaymentsByBooking(pnr);
      return Result.success(result);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<PaymentReceipt>> getPaymentReceipt(String receiptNumber) async {
    try {
      final result = await _remote.getPaymentReceipt(receiptNumber);
      return Result.success(result);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<void>> cancelPendingBooking({
    required String pnr,
    String reason = 'Cancelled by passenger before payment',
  }) async {
    try {
      await _remote.cancelPendingBooking(pnr: pnr, reason: reason);
      await _local.clearPendingCheckout();
      return const Result.success(null);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<void> savePendingCheckout({
    required String pnr,
    required String sessionId,
  }) {
    return _local.savePendingCheckout(pnr: pnr, sessionId: sessionId);
  }

  @override
  PendingCheckoutContext? getPendingCheckout() {
    return _local.getPendingCheckout();
  }

  @override
  Future<void> clearPendingCheckout() {
    return _local.clearPendingCheckout();
  }
}
