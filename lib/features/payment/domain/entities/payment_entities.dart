import 'package:equatable/equatable.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';

/// Response returned by `POST /api/payments/initiate/`.
/// Supports Variant A (`checkout_url` + `session_id`) as default per O-03,
/// while defensively retaining Variant B (`client_secret` + `publishable_key`).
class PaymentInitiation extends Equatable {
  const PaymentInitiation({
    required this.pnr,
    required this.checkoutUrl,
    required this.sessionId,
    this.paymentId = '',
    this.status = 'INITIATED',
    this.clientSecret = '',
    this.publishableKey = '',
  });

  final String pnr;
  final String checkoutUrl;
  final String sessionId;
  final String paymentId;
  final String status;
  final String clientSecret;
  final String publishableKey;

  bool get hasCheckoutUrl => checkoutUrl.trim().isNotEmpty;

  @override
  List<Object?> get props => [
        pnr,
        checkoutUrl,
        sessionId,
        paymentId,
        status,
        clientSecret,
        publishableKey,
      ];
}

/// Response returned by `/api/payments/verify-stripe-session/` or `/confirm-mock/`.
class PaymentVerification extends Equatable {
  const PaymentVerification({
    required this.pnr,
    required this.sessionId,
    required this.status,
    this.paymentStatus = '',
    this.receiptNumber = '',
    this.amountPaid,
    this.currency = 'PKR',
    this.message = '',
  });

  final String pnr;
  final String sessionId;
  final String status;
  final String paymentStatus;
  final String receiptNumber;
  final double? amountPaid;
  final String currency;
  final String message;

  bool get isPaidOrConfirmed {
    final s = status.trim().toUpperCase();
    final ps = paymentStatus.trim().toUpperCase();
    return s == 'CONFIRMED' ||
        s == 'SUCCESS' ||
        s == 'COMPLETED' ||
        s == 'SUCCEEDED' ||
        s == 'PAID' ||
        ps == 'PAID' ||
        ps == 'SUCCEEDED' ||
        ps == 'COMPLETE';
  }

  bool get isExplicitlyUnpaidOrFailed {
    final s = status.trim().toUpperCase();
    final ps = paymentStatus.trim().toUpperCase();
    return s == 'FAILED' ||
        s == 'CANCELLED' ||
        s == 'CANCELED' ||
        ps == 'UNPAID' ||
        ps == 'FAILED' ||
        ps == 'CANCELLED' ||
        ps == 'CANCELED';
  }

  bool get isExpired {
    final s = status.trim().toUpperCase();
    final ps = paymentStatus.trim().toUpperCase();
    return s == 'EXPIRED' || ps == 'EXPIRED';
  }

  @override
  List<Object?> get props => [
        pnr,
        sessionId,
        status,
        paymentStatus,
        receiptNumber,
        amountPaid,
        currency,
        message,
      ];
}

/// Payment history entry returned by `GET /api/payments/booking/{pnr}/`.
class PaymentRecord extends Equatable {
  const PaymentRecord({
    required this.id,
    required this.pnr,
    required this.method,
    required this.status,
    required this.amount,
    this.currency = 'PKR',
    this.receiptNumber = '',
    this.sessionId = '',
    this.paidAtUtc,
  });

  final String id;
  final String pnr;
  final String method;
  final String status;
  final double amount;
  final String currency;
  final String receiptNumber;
  final String sessionId;
  final DateTime? paidAtUtc;

  @override
  List<Object?> get props => [
        id,
        pnr,
        method,
        status,
        amount,
        currency,
        receiptNumber,
        sessionId,
        paidAtUtc,
      ];
}

/// Official receipt returned by `GET /api/payments/receipt/{receipt_number}/`.
class PaymentReceipt extends Equatable {
  const PaymentReceipt({
    required this.receiptNumber,
    required this.pnr,
    required this.grossFare,
    required this.discountAmount,
    required this.taxAmount,
    required this.serviceFee,
    required this.totalPaid,
    this.currency = 'PKR',
    this.paymentMethod = 'STRIPE',
    this.routeName = '',
    this.passengerName = '',
    this.seatNumbers = const [],
    this.paidAtUtc,
  });

  final String receiptNumber;
  final String pnr;
  final double grossFare;
  final double discountAmount;
  final double taxAmount;
  final double serviceFee;
  final double totalPaid;
  final String currency;
  final String paymentMethod;
  final String routeName;
  final String passengerName;
  final List<String> seatNumbers;
  final DateTime? paidAtUtc;

  @override
  List<Object?> get props => [
        receiptNumber,
        pnr,
        grossFare,
        discountAmount,
        taxAmount,
        serviceFee,
        totalPaid,
        currency,
        paymentMethod,
        routeName,
        passengerName,
        seatNumbers,
        paidAtUtc,
      ];
}

/// Booking snapshot used on Payment (`SCR-032`) and Checkout Return (`SCR-034`).
class BookingPaymentSnapshot extends Equatable {
  const BookingPaymentSnapshot({
    required this.id,
    required this.pnr,
    required this.status,
    required this.totalGrossFare,
    required this.discountAmount,
    required this.taxAmount,
    required this.serviceFee,
    required this.netAmount,
    required this.expiresAtUtc,
    this.currency = 'PKR',
    this.routeLabel = '',
    this.originTerminal = '',
    this.destinationTerminal = '',
    this.departureTimeUtc,
    this.arrivalTimeUtc,
    this.seatNumbers = const [],
    this.receiptNumber = '',
  });

  factory BookingPaymentSnapshot.fromBookingCreated(BookingCreated created) {
    return BookingPaymentSnapshot(
      id: created.id,
      pnr: created.pnr,
      status: created.status,
      totalGrossFare: created.totalGrossFare,
      discountAmount: created.discountAmount,
      taxAmount: created.taxAmount,
      serviceFee: created.serviceFee,
      netAmount: created.netAmount,
      expiresAtUtc: created.expiresAtUtc,
      currency: created.currency,
      routeLabel: created.routeLabel,
      seatNumbers: created.seatNumbers,
    );
  }

  final String id;
  final String pnr;
  final String status;
  final double totalGrossFare;
  final double discountAmount;
  final double taxAmount;
  final double serviceFee;
  final double netAmount;
  final DateTime? expiresAtUtc;
  final String currency;
  final String routeLabel;
  final String originTerminal;
  final String destinationTerminal;
  final DateTime? departureTimeUtc;
  final DateTime? arrivalTimeUtc;
  final List<String> seatNumbers;
  final String receiptNumber;

  String get normalizedStatus => status.trim().toUpperCase();
  bool get isConfirmed => normalizedStatus == 'CONFIRMED';
  bool get isExpired => normalizedStatus == 'EXPIRED';
  bool get isCancelled => normalizedStatus == 'CANCELLED';
  bool get isFailed => normalizedStatus == 'FAILED';
  bool get isPending =>
      normalizedStatus == 'PENDING' || normalizedStatus == 'INITIATED';

  @override
  List<Object?> get props => [
        id,
        pnr,
        status,
        totalGrossFare,
        discountAmount,
        taxAmount,
        serviceFee,
        netAmount,
        expiresAtUtc,
        currency,
        routeLabel,
        originTerminal,
        destinationTerminal,
        departureTimeUtc,
        arrivalTimeUtc,
        seatNumbers,
        receiptNumber,
      ];
}

/// Minimal persisted context stored before launching external Stripe Checkout so
/// deep-link returns always resolve the active booking PNR & session ID.
class PendingCheckoutContext extends Equatable {
  const PendingCheckoutContext({
    required this.pnr,
    required this.sessionId,
  });

  final String pnr;
  final String sessionId;

  @override
  List<Object?> get props => [pnr, sessionId];
}
