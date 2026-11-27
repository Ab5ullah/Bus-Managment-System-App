import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/cancellations/domain/entities/cancellation_entities.dart';

class CancellationPolicyTierModel extends CancellationPolicyTier {
  const CancellationPolicyTierModel({
    required super.id,
    required super.name,
    required super.refundPercentage,
    super.description,
    super.minHoursBeforeDeparture,
    super.maxHoursBeforeDeparture,
    super.cancellationFeePercentage,
  });

  factory CancellationPolicyTierModel.fromJson(Map<String, dynamic> json) {
    int? parseInt(dynamic v) =>
        v == null ? null : (v is num ? v.toInt() : int.tryParse(v.toString()));

    return CancellationPolicyTierModel(
      id: (json['id'] ?? '').toString(),
      name: (json['policy_name'] ?? json['name'] ?? json['title'] ?? '').toString(),
      refundPercentage: CurrencyFormatter.parseAmount(
            json['refund_percentage'] ?? json['refund_percent'],
          ) ??
          0,
      description: (json['description'] ?? '').toString(),
      minHoursBeforeDeparture:
          parseInt(json['min_hours_before_departure'] ?? json['min_hours']),
      maxHoursBeforeDeparture:
          parseInt(json['max_hours_before_departure'] ?? json['max_hours']),
      cancellationFeePercentage: CurrencyFormatter.parseAmount(
            json['cancellation_fee_percentage'] ?? json['fee_percentage'],
          ) ??
          0,
    );
  }

  static List<CancellationPolicyTierModel> parseList(dynamic raw) {
    List<dynamic> list = const [];
    if (raw is List) {
      list = raw;
    } else if (raw is Map<String, dynamic>) {
      final candidate = raw['policies'] ?? raw['tiers'] ?? raw['results'];
      if (candidate is List) list = candidate;
    }
    return list
        .whereType<Map<String, dynamic>>()
        .map(CancellationPolicyTierModel.fromJson)
        .toList(growable: false);
  }
}

class RefundEstimateModel extends RefundEstimate {
  const RefundEstimateModel({
    required super.pnr,
    required super.policyName,
    required super.refundPercentage,
    required super.fareRefunded,
    required super.taxRefunded,
    required super.cancellationFee,
    required super.nonRefundableServiceFee,
    required super.netRefundAmount,
    super.currency,
    super.seatIds,
  });

  factory RefundEstimateModel.fromJson(
    Map<String, dynamic> rawJson, {
    String fallbackPnr = '',
    List<String> fallbackSeatIds = const [],
  }) {
    final json = rawJson['estimate'] is Map<String, dynamic>
        ? rawJson['estimate'] as Map<String, dynamic>
        : rawJson;
    final policyObj = json['policy'] is Map<String, dynamic>
        ? json['policy'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final seatIds = <String>[];
    if (json['seat_ids'] is List) {
      for (final s in json['seat_ids'] as List) {
        seatIds.add(s.toString());
      }
    }

    return RefundEstimateModel(
      pnr: (json['pnr'] ?? fallbackPnr).toString(),
      policyName: (json['policy_name'] ??
              policyObj['name'] ??
              policyObj['policy_name'] ??
              json['policy_tier'] ??
              '')
          .toString(),
      refundPercentage: CurrencyFormatter.parseAmount(
            json['refund_percentage'] ??
                json['refund_percent'] ??
                policyObj['refund_percentage'],
          ) ??
          0,
      fareRefunded: CurrencyFormatter.parseAmount(
            json['fare_refunded'] ??
                json['gross_refund_amount'] ??
                json['fare_amount'],
          ) ??
          0,
      taxRefunded:
          CurrencyFormatter.parseAmount(json['tax_refunded'] ?? json['tax_amount']) ??
              0,
      cancellationFee:
          CurrencyFormatter.parseAmount(json['cancellation_fee']) ?? 0,
      nonRefundableServiceFee: CurrencyFormatter.parseAmount(
            json['non_refundable_service_fee'] ?? json['service_fee'],
          ) ??
          0,
      netRefundAmount: CurrencyFormatter.parseAmount(
            json['net_refund_amount'] ?? json['refund_amount'],
          ) ??
          0,
      currency: (json['currency'] ?? 'PKR').toString(),
      seatIds: seatIds.isNotEmpty ? seatIds : fallbackSeatIds,
    );
  }
}

class CancellationResultModel extends CancellationResult {
  const CancellationResultModel({
    required super.pnr,
    required super.status,
    required super.netRefundAmount,
    super.refundNumber,
    super.currency,
    super.message,
  });

  factory CancellationResultModel.fromJson(
    Map<String, dynamic> json, {
    String fallbackPnr = '',
  }) {
    final refundObj = json['refund'] is Map<String, dynamic>
        ? json['refund'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final bookingObj = json['booking'] is Map<String, dynamic>
        ? json['booking'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return CancellationResultModel(
      pnr: (json['pnr'] ?? bookingObj['pnr'] ?? fallbackPnr).toString(),
      status: (json['status'] ?? bookingObj['status'] ?? 'CANCELLED')
          .toString()
          .toUpperCase(),
      refundNumber: (json['refund_number'] ?? refundObj['refund_number'] ?? '')
          .toString(),
      netRefundAmount: CurrencyFormatter.parseAmount(
            json['net_refund_amount'] ??
                json['refund_amount'] ??
                refundObj['net_refund_amount'] ??
                refundObj['amount'],
          ) ??
          0,
      currency:
          (json['currency'] ?? refundObj['currency'] ?? 'PKR').toString(),
      message: (json['message'] ?? '').toString(),
    );
  }
}

class RefundRecordModel extends RefundRecord {
  const RefundRecordModel({
    required super.id,
    required super.refundNumber,
    required super.pnr,
    required super.netRefundAmount,
    required super.status,
    super.currency,
    super.reason,
    super.seatNumbers,
    super.createdAtUtc,
    super.processedAtUtc,
  });

  factory RefundRecordModel.fromJson(
    Map<String, dynamic> json, {
    String fallbackPnr = '',
  }) {
    final seats = <String>[];
    final seatsRaw = json['seat_numbers'] ?? json['seats'];
    if (seatsRaw is List) {
      for (final s in seatsRaw) {
        if (s is Map<String, dynamic>) {
          final n = (s['seat_number'] ?? '').toString();
          if (n.isNotEmpty) seats.add(n);
        } else {
          seats.add(s.toString());
        }
      }
    }

    return RefundRecordModel(
      id: (json['id'] ?? '').toString(),
      refundNumber: (json['refund_number'] ?? json['number'] ?? '').toString(),
      pnr: (json['pnr'] ?? json['booking_pnr'] ?? fallbackPnr).toString(),
      netRefundAmount: CurrencyFormatter.parseAmount(
            json['net_refund_amount'] ?? json['amount'],
          ) ??
          0,
      status: (json['status'] ?? 'REQUESTED').toString().toUpperCase(),
      currency: (json['currency'] ?? 'PKR').toString(),
      reason: (json['reason'] ?? '').toString(),
      seatNumbers: seats,
      createdAtUtc: DateTimeUtils.parseUtc(
        (json['created_at'] ?? json['requested_at'])?.toString(),
      ),
      processedAtUtc: DateTimeUtils.parseUtc(
        (json['processed_at'] ?? json['completed_at'])?.toString(),
      ),
    );
  }

  static List<RefundRecordModel> parseList(
    dynamic raw, {
    String fallbackPnr = '',
  }) {
    List<dynamic> list = const [];
    var wrapperPnr = fallbackPnr;
    if (raw is List) {
      list = raw;
    } else if (raw is Map<String, dynamic>) {
      wrapperPnr = (raw['pnr'] ?? fallbackPnr).toString();
      final candidate = raw['refunds'] ?? raw['results'] ?? raw['items'];
      if (candidate is List) {
        list = candidate;
      } else if (raw.containsKey('refund_number')) {
        list = [raw];
      }
    }
    return list
        .whereType<Map<String, dynamic>>()
        .map((e) => RefundRecordModel.fromJson(e, fallbackPnr: wrapperPnr))
        .toList(growable: false);
  }
}
