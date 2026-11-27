import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/payment/domain/entities/payment_entities.dart';

abstract interface class PaymentRepository {
  Future<Result<PaymentInitiation>> initiatePayment({required String pnr});

  Future<Result<PaymentVerification>> verifyStripeSession({
    required String sessionId,
    String? pnr,
  });

  Future<Result<PaymentVerification>> confirmMockPayment({
    required String pnr,
    String status = 'SUCCESS',
  });

  Future<Result<BookingPaymentSnapshot>> getBookingStatus(String pnr);

  Future<Result<List<PaymentRecord>>> getPaymentsByBooking(String pnr);

  Future<Result<PaymentReceipt>> getPaymentReceipt(String receiptNumber);

  Future<Result<void>> cancelPendingBooking({
    required String pnr,
    String reason = 'Cancelled by passenger before payment',
  });

  Future<void> savePendingCheckout({
    required String pnr,
    required String sessionId,
  });

  PendingCheckoutContext? getPendingCheckout();

  Future<void> clearPendingCheckout();
}
