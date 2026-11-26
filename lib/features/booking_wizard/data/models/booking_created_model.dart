import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';

class SavedPassengerBriefModel extends SavedPassengerBrief {
  const SavedPassengerBriefModel({
    required super.id,
    required super.fullName,
    required super.gender,
    super.age,
    super.cnicOrId,
  });

  factory SavedPassengerBriefModel.fromJson(Map<String, dynamic> json) {
    final ageRaw = json['age'];
    final int? age = ageRaw == null
        ? null
        : (ageRaw is num ? ageRaw.toInt() : int.tryParse(ageRaw.toString()));

    return SavedPassengerBriefModel(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['name'] ?? '').toString(),
      gender: (json['gender'] ?? 'MALE').toString().toUpperCase(),
      age: age,
      cnicOrId:
          (json['cnic_id_number'] ?? json['cnic_or_id'] ?? json['cnic'] ?? '')
              .toString(),
    );
  }
}

class CouponQuoteModel extends CouponQuote {
  const CouponQuoteModel({
    required super.code,
    required super.discountAmount,
    required super.projectedTaxAmount,
    required super.projectedServiceFee,
    required super.projectedNetPayable,
  });

  factory CouponQuoteModel.fromJson(
    Map<String, dynamic> json, {
    required String code,
  }) {
    return CouponQuoteModel(
      code: (json['code'] ?? code).toString().toUpperCase(),
      discountAmount:
          CurrencyFormatter.parseAmount(json['discount_amount']) ?? 0,
      projectedTaxAmount: CurrencyFormatter.parseAmount(
            json['projected_tax_amount'] ?? json['tax_amount'],
          ) ??
          0,
      projectedServiceFee: CurrencyFormatter.parseAmount(
            json['projected_service_fee'] ?? json['service_fee'],
          ) ??
          0,
      projectedNetPayable: CurrencyFormatter.parseAmount(
            json['projected_net_payable'] ?? json['net_amount'],
          ) ??
          0,
    );
  }
}

class BookingCreatedModel extends BookingCreated {
  const BookingCreatedModel({
    required super.id,
    required super.pnr,
    required super.status,
    required super.totalGrossFare,
    required super.discountAmount,
    required super.taxAmount,
    required super.serviceFee,
    required super.netAmount,
    required super.expiresAtUtc,
    super.routeLabel,
    super.seatNumbers,
    super.currency,
  });

  factory BookingCreatedModel.fromJson(
    Map<String, dynamic> json, {
    String routeLabel = '',
  }) {
    final seatsRaw = json['seats'] ?? json['locked_seats'];
    final seatNumbers = <String>[];
    if (seatsRaw is List) {
      for (final item in seatsRaw) {
        if (item is Map<String, dynamic>) {
          final numStr = (item['seat_number'] ?? '').toString();
          if (numStr.isNotEmpty) seatNumbers.add(numStr);
        } else {
          seatNumbers.add(item.toString());
        }
      }
    }

    return BookingCreatedModel(
      id: (json['id'] ?? '').toString(),
      pnr: (json['pnr'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      totalGrossFare:
          CurrencyFormatter.parseAmount(json['total_gross_fare']) ?? 0,
      discountAmount:
          CurrencyFormatter.parseAmount(json['discount_amount']) ?? 0,
      taxAmount: CurrencyFormatter.parseAmount(json['tax_amount']) ?? 0,
      serviceFee: CurrencyFormatter.parseAmount(json['service_fee']) ?? 0,
      netAmount: CurrencyFormatter.parseAmount(json['net_amount']) ?? 0,
      expiresAtUtc: DateTimeUtils.parseUtc(json['expires_at']?.toString()),
      routeLabel: (json['route_name'] ?? routeLabel).toString(),
      seatNumbers: seatNumbers,
      currency: (json['currency'] ?? 'PKR').toString(),
    );
  }
}
