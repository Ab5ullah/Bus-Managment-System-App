import 'package:equatable/equatable.dart';

/// Public cancellation tier returned by `GET /api/cancellations/policies/`.
class CancellationPolicyTier extends Equatable {
  const CancellationPolicyTier({
    required this.id,
    required this.name,
    required this.refundPercentage,
    this.description = '',
    this.minHoursBeforeDeparture,
    this.maxHoursBeforeDeparture,
    this.cancellationFeePercentage = 0,
  });

  final String id;
  final String name;
  final double refundPercentage;
  final String description;
  final int? minHoursBeforeDeparture;
  final int? maxHoursBeforeDeparture;
  final double cancellationFeePercentage;

  @override
  List<Object?> get props => [
        id,
        name,
        refundPercentage,
        description,
        minHoursBeforeDeparture,
        maxHoursBeforeDeparture,
        cancellationFeePercentage,
      ];
}

/// Refund calculation preview returned by `POST /api/cancellations/estimate/`.
class RefundEstimate extends Equatable {
  const RefundEstimate({
    required this.pnr,
    required this.policyName,
    required this.refundPercentage,
    required this.fareRefunded,
    required this.taxRefunded,
    required this.cancellationFee,
    required this.nonRefundableServiceFee,
    required this.netRefundAmount,
    this.currency = 'PKR',
    this.seatIds = const [],
  });

  final String pnr;
  final String policyName;
  final double refundPercentage;
  final double fareRefunded;
  final double taxRefunded;
  final double cancellationFee;
  final double nonRefundableServiceFee;
  final double netRefundAmount;
  final String currency;
  final List<String> seatIds;

  bool get isNonRefundable => netRefundAmount <= 0;

  @override
  List<Object?> get props => [
        pnr,
        policyName,
        refundPercentage,
        fareRefunded,
        taxRefunded,
        cancellationFee,
        nonRefundableServiceFee,
        netRefundAmount,
        currency,
        seatIds,
      ];
}

/// Response returned after `cancel-booking` or `cancel-seats`.
class CancellationResult extends Equatable {
  const CancellationResult({
    required this.pnr,
    required this.status,
    required this.netRefundAmount,
    this.refundNumber = '',
    this.currency = 'PKR',
    this.message = '',
  });

  final String pnr;
  final String status;
  final double netRefundAmount;
  final String refundNumber;
  final String currency;
  final String message;

  @override
  List<Object?> get props => [
        pnr,
        status,
        netRefundAmount,
        refundNumber,
        currency,
        message,
      ];
}

/// Audit refund record returned by `GET /api/cancellations/refunds/{pnr}/`.
class RefundRecord extends Equatable {
  const RefundRecord({
    required this.id,
    required this.refundNumber,
    required this.pnr,
    required this.netRefundAmount,
    required this.status,
    this.currency = 'PKR',
    this.reason = '',
    this.seatNumbers = const [],
    this.createdAtUtc,
    this.processedAtUtc,
  });

  final String id;
  final String refundNumber;
  final String pnr;
  final double netRefundAmount;
  final String status;
  final String currency;
  final String reason;
  final List<String> seatNumbers;
  final DateTime? createdAtUtc;
  final DateTime? processedAtUtc;

  bool get isProcessed => status.trim().toUpperCase() == 'PROCESSED';

  @override
  List<Object?> get props => [
        id,
        refundNumber,
        pnr,
        netRefundAmount,
        status,
        currency,
        reason,
        seatNumbers,
        createdAtUtc,
        processedAtUtc,
      ];
}
