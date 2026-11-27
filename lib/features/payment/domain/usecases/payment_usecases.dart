import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/payment/domain/entities/payment_entities.dart';
import 'package:bus_app/features/payment/domain/repositories/payment_repository.dart';

class InitiatePaymentUseCase {
  const InitiatePaymentUseCase(this._repository);
  final PaymentRepository _repository;

  Future<Result<PaymentInitiation>> call({required String pnr}) {
    return _repository.initiatePayment(pnr: pnr);
  }
}

class VerifyStripeSessionUseCase {
  const VerifyStripeSessionUseCase(this._repository);
  final PaymentRepository _repository;

  Future<Result<PaymentVerification>> call({
    required String sessionId,
    String? pnr,
  }) {
    return _repository.verifyStripeSession(sessionId: sessionId, pnr: pnr);
  }
}

class ConfirmMockPaymentUseCase {
  const ConfirmMockPaymentUseCase(this._repository);
  final PaymentRepository _repository;

  Future<Result<PaymentVerification>> call({
    required String pnr,
    String status = 'SUCCESS',
  }) {
    return _repository.confirmMockPayment(pnr: pnr, status: status);
  }
}

class GetBookingPaymentStatusUseCase {
  const GetBookingPaymentStatusUseCase(this._repository);
  final PaymentRepository _repository;

  Future<Result<BookingPaymentSnapshot>> call(String pnr) {
    return _repository.getBookingStatus(pnr);
  }
}

class GetPaymentsByBookingUseCase {
  const GetPaymentsByBookingUseCase(this._repository);
  final PaymentRepository _repository;

  Future<Result<List<PaymentRecord>>> call(String pnr) {
    return _repository.getPaymentsByBooking(pnr);
  }
}

class GetPaymentReceiptUseCase {
  const GetPaymentReceiptUseCase(this._repository);
  final PaymentRepository _repository;

  Future<Result<PaymentReceipt>> call(String receiptNumber) {
    return _repository.getPaymentReceipt(receiptNumber);
  }
}

class CancelPendingBookingUseCase {
  const CancelPendingBookingUseCase(this._repository);
  final PaymentRepository _repository;

  Future<Result<void>> call({
    required String pnr,
    String reason = 'Cancelled by passenger before payment',
  }) {
    return _repository.cancelPendingBooking(pnr: pnr, reason: reason);
  }
}
