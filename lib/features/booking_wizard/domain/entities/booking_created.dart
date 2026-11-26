import 'package:equatable/equatable.dart';

class SavedPassengerBrief extends Equatable {
  const SavedPassengerBrief({
    required this.id,
    required this.fullName,
    required this.gender,
    this.age,
    this.cnicOrId = '',
  });

  final String id;
  final String fullName;
  final String gender;
  final int? age;
  final String cnicOrId;

  @override
  List<Object?> get props => [id, fullName, gender, age, cnicOrId];
}

class CouponQuote extends Equatable {
  const CouponQuote({
    required this.code,
    required this.discountAmount,
    required this.projectedTaxAmount,
    required this.projectedServiceFee,
    required this.projectedNetPayable,
  });

  final String code;
  final double discountAmount;
  final double projectedTaxAmount;
  final double projectedServiceFee;
  final double projectedNetPayable;

  @override
  List<Object?> get props => [
        code,
        discountAmount,
        projectedTaxAmount,
        projectedServiceFee,
        projectedNetPayable,
      ];
}

class PassengerInput extends Equatable {
  const PassengerInput({
    required this.seatId,
    required this.passengerName,
    required this.gender,
    this.age,
    required this.cnicOrId,
  });

  final String seatId;
  final String passengerName;
  final String gender;
  final int? age;
  final String cnicOrId;

  @override
  List<Object?> get props => [seatId, passengerName, gender, age, cnicOrId];
}

class BookingCreated extends Equatable {
  const BookingCreated({
    required this.id,
    required this.pnr,
    required this.status,
    required this.totalGrossFare,
    required this.discountAmount,
    required this.taxAmount,
    required this.serviceFee,
    required this.netAmount,
    required this.expiresAtUtc,
    this.routeLabel = '',
    this.seatNumbers = const [],
    this.currency = 'PKR',
  });

  final String id;
  final String pnr;
  final String status;
  final double totalGrossFare;
  final double discountAmount;
  final double taxAmount;
  final double serviceFee;
  final double netAmount;
  final DateTime? expiresAtUtc;
  final String routeLabel;
  final List<String> seatNumbers;
  final String currency;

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
        routeLabel,
        seatNumbers,
        currency,
      ];
}
