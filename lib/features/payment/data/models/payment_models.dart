import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/payment/domain/entities/payment_entities.dart';

class PaymentInitiationModel extends PaymentInitiation {
  const PaymentInitiationModel({
    required super.pnr,
    required super.checkoutUrl,
    required super.sessionId,
    super.paymentId,
    super.status,
    super.clientSecret,
    super.publishableKey,
  });

  factory PaymentInitiationModel.fromJson(
    Map<String, dynamic> json, {
    String fallbackPnr = '',
  }) {
    final paymentObj = json['payment'] is Map<String, dynamic>
        ? json['payment'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final gatewayObj = json['gateway'] is Map<String, dynamic>
        ? json['gateway'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawDataObj = gatewayObj['raw_data'] is Map<String, dynamic>
        ? gatewayObj['raw_data'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return PaymentInitiationModel(
      pnr: (json['pnr'] ??
              paymentObj['pnr'] ??
              paymentObj['booking_pnr'] ??
              fallbackPnr)
          .toString(),
      checkoutUrl: (json['checkout_url'] ??
              json['url'] ??
              json['payment_url'] ??
              gatewayObj['checkout_url'] ??
              gatewayObj['url'] ??
              rawDataObj['url'] ??
              paymentObj['checkout_url'] ??
              '')
          .toString(),
      sessionId: (json['session_id'] ??
              json['stripe_session_id'] ??
              gatewayObj['session_id'] ??
              gatewayObj['gateway_reference'] ??
              rawDataObj['id'] ??
              paymentObj['session_id'] ??
              paymentObj['stripe_session_id'] ??
              paymentObj['gateway_reference'] ??
              '')
          .toString(),
      paymentId: (json['payment_id'] ?? json['id'] ?? paymentObj['id'] ?? '')
          .toString(),
      status: (json['status'] ?? paymentObj['status'] ?? 'INITIATED')
          .toString()
          .toUpperCase(),
      clientSecret: (json['client_secret'] ??
              gatewayObj['client_secret'] ??
              paymentObj['client_secret'] ??
              '')
          .toString(),
      publishableKey: (json['publishable_key'] ??
              gatewayObj['publishable_key'] ??
              paymentObj['publishable_key'] ??
              '')
          .toString(),
    );
  }
}

class PaymentVerificationModel extends PaymentVerification {
  const PaymentVerificationModel({
    required super.pnr,
    required super.sessionId,
    required super.status,
    super.paymentStatus,
    super.receiptNumber,
    super.amountPaid,
    super.currency,
    super.message,
  });

  factory PaymentVerificationModel.fromJson(
    Map<String, dynamic> json, {
    String fallbackPnr = '',
    String fallbackSessionId = '',
  }) {
    final paymentObj = json['payment'] is Map<String, dynamic>
        ? json['payment'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final bookingObj = json['booking'] is Map<String, dynamic>
        ? json['booking'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final receiptObj = json['receipt'] is Map<String, dynamic>
        ? json['receipt'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return PaymentVerificationModel(
      pnr: (json['pnr'] ??
              bookingObj['pnr'] ??
              paymentObj['pnr'] ??
              fallbackPnr)
          .toString(),
      sessionId: (json['session_id'] ??
              paymentObj['session_id'] ??
              fallbackSessionId)
          .toString(),
      status: (json['status'] ??
              bookingObj['status'] ??
              paymentObj['status'] ??
              'PENDING')
          .toString()
          .toUpperCase(),
      paymentStatus: (json['payment_status'] ??
              paymentObj['payment_status'] ??
              paymentObj['status'] ??
              '')
          .toString()
          .toUpperCase(),
      receiptNumber: (json['receipt_number'] ??
              receiptObj['receipt_number'] ??
              paymentObj['receipt_number'] ??
              '')
          .toString(),
      amountPaid: CurrencyFormatter.parseAmount(
        json['amount_paid'] ?? json['amount'] ?? paymentObj['amount'],
      ),
      currency:
          (json['currency'] ?? paymentObj['currency'] ?? 'PKR').toString(),
      message: (json['message'] ?? '').toString(),
    );
  }
}

class PaymentRecordModel extends PaymentRecord {
  const PaymentRecordModel({
    required super.id,
    required super.pnr,
    required super.method,
    required super.status,
    required super.amount,
    super.currency,
    super.receiptNumber,
    super.sessionId,
    super.paidAtUtc,
  });

  factory PaymentRecordModel.fromJson(
    Map<String, dynamic> json, {
    String fallbackPnr = '',
  }) {
    final receiptObj = json['receipt'] is Map<String, dynamic>
        ? json['receipt'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return PaymentRecordModel(
      id: (json['id'] ?? json['payment_id'] ?? '').toString(),
      pnr: (json['pnr'] ?? json['booking_pnr'] ?? fallbackPnr).toString(),
      method: (json['payment_method'] ?? json['method'] ?? 'STRIPE')
          .toString()
          .toUpperCase(),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      amount: CurrencyFormatter.parseAmount(
            json['amount'] ?? json['amount_paid'] ?? json['net_amount'],
          ) ??
          0,
      currency: (json['currency'] ?? 'PKR').toString(),
      receiptNumber:
          (json['receipt_number'] ?? receiptObj['receipt_number'] ?? '')
              .toString(),
      sessionId:
          (json['session_id'] ?? json['stripe_session_id'] ?? '').toString(),
      paidAtUtc: DateTimeUtils.parseUtc(
        (json['paid_at'] ?? json['created_at'])?.toString(),
      ),
    );
  }

  static List<PaymentRecordModel> parseList(
    dynamic raw, {
    String fallbackPnr = '',
  }) {
    List<dynamic> items = const [];
    if (raw is List) {
      items = raw;
    } else if (raw is Map<String, dynamic>) {
      final candidate = raw['payments'] ?? raw['results'] ?? raw['items'];
      if (candidate is List) {
        items = candidate;
      } else if (raw.containsKey('status') || raw.containsKey('amount')) {
        items = [raw];
      }
    }
    return items
        .whereType<Map<String, dynamic>>()
        .map((e) => PaymentRecordModel.fromJson(e, fallbackPnr: fallbackPnr))
        .toList(growable: false);
  }
}

class PaymentReceiptModel extends PaymentReceipt {
  const PaymentReceiptModel({
    required super.receiptNumber,
    required super.pnr,
    required super.grossFare,
    required super.discountAmount,
    required super.taxAmount,
    required super.serviceFee,
    required super.totalPaid,
    super.currency,
    super.paymentMethod,
    super.routeName,
    super.passengerName,
    super.seatNumbers,
    super.paidAtUtc,
  });

  factory PaymentReceiptModel.fromJson(
    Map<String, dynamic> rawJson, {
    String fallbackReceiptNumber = '',
    String fallbackPnr = '',
  }) {
    final json = rawJson['receipt'] is Map<String, dynamic>
        ? rawJson['receipt'] as Map<String, dynamic>
        : rawJson;
    final breakdown = json['fare_breakdown'] is Map<String, dynamic>
        ? json['fare_breakdown'] as Map<String, dynamic>
        : (json['breakdown'] is Map<String, dynamic>
            ? json['breakdown'] as Map<String, dynamic>
            : const <String, dynamic>{});

    final seatsRaw = json['seats'] ?? json['seat_numbers'];
    final seats = <String>[];
    if (seatsRaw is List) {
      for (final s in seatsRaw) {
        if (s is Map<String, dynamic>) {
          final label = (s['seat_number'] ?? '').toString();
          if (label.isNotEmpty) seats.add(label);
        } else {
          seats.add(s.toString());
        }
      }
    }

    return PaymentReceiptModel(
      receiptNumber:
          (json['receipt_number'] ?? fallbackReceiptNumber).toString(),
      pnr: (json['pnr'] ?? json['booking_pnr'] ?? fallbackPnr).toString(),
      grossFare: CurrencyFormatter.parseAmount(
            json['total_gross_fare'] ??
                json['gross_fare'] ??
                json['base_fare'] ??
                breakdown['gross_fare'] ??
                breakdown['total_gross_fare'],
          ) ??
          0,
      discountAmount: CurrencyFormatter.parseAmount(
            json['discount_amount'] ?? breakdown['discount_amount'],
          ) ??
          0,
      taxAmount: CurrencyFormatter.parseAmount(
            json['tax_amount'] ?? breakdown['tax_amount'],
          ) ??
          0,
      serviceFee: CurrencyFormatter.parseAmount(
            json['service_fee'] ?? breakdown['service_fee'],
          ) ??
          0,
      totalPaid: CurrencyFormatter.parseAmount(
            json['total_paid'] ??
                json['amount_paid'] ??
                json['net_amount'] ??
                json['amount'] ??
                breakdown['total_paid'],
          ) ??
          0,
      currency: (json['currency'] ?? 'PKR').toString(),
      paymentMethod:
          (json['payment_method'] ?? json['method'] ?? 'STRIPE').toString(),
      routeName: (json['route_name'] ?? '').toString(),
      passengerName: (json['passenger_name'] ?? '').toString(),
      seatNumbers: seats,
      paidAtUtc: DateTimeUtils.parseUtc(
        (json['paid_at'] ?? json['issued_at'] ?? json['created_at'])
            ?.toString(),
      ),
    );
  }
}

class BookingPaymentSnapshotModel extends BookingPaymentSnapshot {
  const BookingPaymentSnapshotModel({
    required super.id,
    required super.pnr,
    required super.status,
    required super.totalGrossFare,
    required super.discountAmount,
    required super.taxAmount,
    required super.serviceFee,
    required super.netAmount,
    required super.expiresAtUtc,
    super.currency,
    super.routeLabel,
    super.originTerminal,
    super.destinationTerminal,
    super.departureTimeUtc,
    super.arrivalTimeUtc,
    super.seatNumbers,
    super.receiptNumber,
  });

  factory BookingPaymentSnapshotModel.fromJson(
    Map<String, dynamic> rawJson, {
    String fallbackPnr = '',
  }) {
    final json = rawJson['booking'] is Map<String, dynamic>
        ? rawJson['booking'] as Map<String, dynamic>
        : rawJson;
    final tripMap = json['trip'] is Map<String, dynamic>
        ? json['trip'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final routeMap = tripMap['route'] is Map<String, dynamic>
        ? tripMap['route'] as Map<String, dynamic>
        : (json['route'] is Map<String, dynamic>
            ? json['route'] as Map<String, dynamic>
            : const <String, dynamic>{});
    final originMap = json['origin'] is Map<String, dynamic>
        ? json['origin'] as Map<String, dynamic>
        : (tripMap['origin'] is Map<String, dynamic>
            ? tripMap['origin'] as Map<String, dynamic>
            : const <String, dynamic>{});
    final destMap = json['destination'] is Map<String, dynamic>
        ? json['destination'] as Map<String, dynamic>
        : (tripMap['destination'] is Map<String, dynamic>
            ? tripMap['destination'] as Map<String, dynamic>
            : const <String, dynamic>{});
    final fareMap = json['fare'] is Map<String, dynamic>
        ? json['fare'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final seatNumbers = <String>[];
    final seatsRaw = json['seats'] ?? json['seat_numbers'] ?? json['passengers'];
    if (seatsRaw is List) {
      for (final s in seatsRaw) {
        if (s is Map<String, dynamic>) {
          final numStr = (s['seat_number'] ?? '').toString();
          if (numStr.isNotEmpty) seatNumbers.add(numStr);
        } else {
          seatNumbers.add(s.toString());
        }
      }
    }

    final originTerminal = (json['origin_terminal'] ??
            originMap['terminal_name'] ??
            originMap['city'] ??
            '')
        .toString();
    final destinationTerminal = (json['destination_terminal'] ??
            destMap['terminal_name'] ??
            destMap['city'] ??
            '')
        .toString();

    var routeLabel = (json['route_name'] ??
            routeMap['name'] ??
            tripMap['route_name'] ??
            '')
        .toString();
    if (routeLabel.isEmpty &&
        originTerminal.isNotEmpty &&
        destinationTerminal.isNotEmpty) {
      routeLabel = '$originTerminal → $destinationTerminal';
    }

    return BookingPaymentSnapshotModel(
      id: (json['id'] ?? '').toString(),
      pnr: (json['pnr'] ?? fallbackPnr).toString(),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      totalGrossFare: CurrencyFormatter.parseAmount(
            json['total_gross_fare'] ?? fareMap['gross'] ?? fareMap['total'],
          ) ??
          0,
      discountAmount: CurrencyFormatter.parseAmount(
            json['discount_amount'] ?? fareMap['discount'],
          ) ??
          0,
      taxAmount: CurrencyFormatter.parseAmount(
            json['tax_amount'] ?? fareMap['tax'],
          ) ??
          0,
      serviceFee: CurrencyFormatter.parseAmount(
            json['service_fee'] ?? fareMap['service_fee'],
          ) ??
          0,
      netAmount: CurrencyFormatter.parseAmount(
            json['net_amount'] ?? fareMap['net'] ?? fareMap['payable'],
          ) ??
          0,
      expiresAtUtc: DateTimeUtils.parseUtc(json['expires_at']?.toString()),
      currency: (json['currency'] ?? fareMap['currency'] ?? 'PKR').toString(),
      routeLabel: routeLabel,
      originTerminal: originTerminal,
      destinationTerminal: destinationTerminal,
      departureTimeUtc: DateTimeUtils.parseUtc(
        (json['departure_time'] ??
                originMap['departure_time'] ??
                tripMap['departure_time'])
            ?.toString(),
      ),
      arrivalTimeUtc: DateTimeUtils.parseUtc(
        (json['arrival_time'] ??
                destMap['arrival_time'] ??
                tripMap['arrival_time'])
            ?.toString(),
      ),
      seatNumbers: seatNumbers,
      receiptNumber: (json['receipt_number'] ?? '').toString(),
    );
  }
}
