import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/bookings/domain/entities/booking_entities.dart';

class BookingSeatDetailModel extends BookingSeatDetail {
  const BookingSeatDetailModel({
    required super.seatId,
    required super.seatNumber,
    required super.passengerName,
    super.passengerGender,
    super.passengerAge,
    super.cnicOrId,
    super.status,
    super.fare,
    super.ticketNumber,
  });

  factory BookingSeatDetailModel.fromJson(Map<String, dynamic> json) {
    final seatObj = json['seat'] is Map<String, dynamic>
        ? json['seat'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final passengerObj = json['passenger'] is Map<String, dynamic>
        ? json['passenger'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final ageRaw = json['passenger_age'] ?? json['age'] ?? passengerObj['age'];
    final int? age = ageRaw == null
        ? null
        : (ageRaw is num ? ageRaw.toInt() : int.tryParse(ageRaw.toString()));

    final seatNum = (json['seat_number'] ??
            seatObj['seat_number'] ??
            json['seat_label'] ??
            '')
        .toString();

    return BookingSeatDetailModel(
      seatId:
          (json['seat_id'] ?? seatObj['id'] ?? json['id'] ?? seatNum).toString(),
      seatNumber: seatNum,
      passengerName: (json['passenger_name'] ??
              passengerObj['full_name'] ??
              passengerObj['name'] ??
              '')
          .toString(),
      passengerGender: (json['passenger_gender'] ??
              json['gender'] ??
              passengerObj['gender'] ??
              '')
          .toString()
          .toUpperCase(),
      passengerAge: age,
      cnicOrId: (json['cnic_or_id'] ??
              json['cnic_id_number'] ??
              passengerObj['cnic_id_number'] ??
              '')
          .toString(),
      status: (json['status'] ?? json['seat_status'] ?? 'ACTIVE')
          .toString()
          .toUpperCase(),
      fare: CurrencyFormatter.parseAmount(
            json['fare'] ?? json['seat_fare'] ?? json['price'] ?? json['amount'],
          ) ??
          0,
      ticketNumber: (json['ticket_number'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'seat_id': seatId,
      'seat_number': seatNumber,
      'passenger_name': passengerName,
      'passenger_gender': passengerGender,
      if (passengerAge != null) 'passenger_age': passengerAge,
      if (cnicOrId.isNotEmpty) 'cnic_or_id': cnicOrId,
      'status': status,
      'fare': fare,
      if (ticketNumber.isNotEmpty) 'ticket_number': ticketNumber,
    };
  }
}

class BookingSummaryModel extends BookingSummary {
  const BookingSummaryModel({
    required super.id,
    required super.pnr,
    required super.status,
    required super.netAmount,
    super.currency,
    super.routeName,
    super.originTerminal,
    super.originCity,
    super.destinationTerminal,
    super.destinationCity,
    super.departureTimeUtc,
    super.arrivalTimeUtc,
    super.seatNumbers,
    super.expiresAtUtc,
    super.createdAtUtc,
  });

  factory BookingSummaryModel.fromJson(Map<String, dynamic> rawJson) {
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
      for (final item in seatsRaw) {
        if (item is Map<String, dynamic>) {
          final label = (item['seat_number'] ?? '').toString();
          if (label.isNotEmpty) seatNumbers.add(label);
        } else {
          seatNumbers.add(item.toString());
        }
      }
    }

    return BookingSummaryModel(
      id: (json['id'] ?? '').toString(),
      pnr: (json['pnr'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      netAmount: CurrencyFormatter.parseAmount(
            json['net_amount'] ??
                json['total_amount'] ??
                fareMap['net'] ??
                fareMap['payable'],
          ) ??
          0,
      currency: (json['currency'] ?? fareMap['currency'] ?? 'PKR').toString(),
      routeName:
          (json['route_name'] ?? routeMap['name'] ?? tripMap['route_name'] ?? '')
              .toString(),
      originTerminal: (json['origin_terminal'] ??
              originMap['terminal_name'] ??
              originMap['name'] ??
              '')
          .toString(),
      originCity:
          (json['origin_city'] ?? originMap['city'] ?? '').toString(),
      destinationTerminal: (json['destination_terminal'] ??
              destMap['terminal_name'] ??
              destMap['name'] ??
              '')
          .toString(),
      destinationCity:
          (json['destination_city'] ?? destMap['city'] ?? '').toString(),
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
      expiresAtUtc: DateTimeUtils.parseUtc(json['expires_at']?.toString()),
      createdAtUtc: DateTimeUtils.parseUtc(
        (json['created_at'] ?? json['booked_at'])?.toString(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pnr': pnr,
      'status': status,
      'net_amount': netAmount,
      'currency': currency,
      'route_name': routeName,
      'origin_terminal': originTerminal,
      'origin_city': originCity,
      'destination_terminal': destinationTerminal,
      'destination_city': destinationCity,
      if (departureTimeUtc != null)
        'departure_time': departureTimeUtc!.toUtc().toIso8601String(),
      if (arrivalTimeUtc != null)
        'arrival_time': arrivalTimeUtc!.toUtc().toIso8601String(),
      'seat_numbers': seatNumbers,
      if (expiresAtUtc != null)
        'expires_at': expiresAtUtc!.toUtc().toIso8601String(),
      if (createdAtUtc != null)
        'created_at': createdAtUtc!.toUtc().toIso8601String(),
    };
  }

  static PaginatedBookings parsePaginated(
    dynamic raw, {
    required int requestedPage,
    int requestedPageSize = AppConstants.defaultPageSize,
  }) {
    List<dynamic> list = const [];
    var totalCount = 0;
    var hasNext = false;
    var page = requestedPage;
    var pageSize = requestedPageSize;

    if (raw is List) {
      list = raw;
      totalCount = raw.length;
    } else if (raw is Map<String, dynamic>) {
      final candidate =
          raw['results'] ?? raw['bookings'] ?? raw['items'] ?? raw['data'];
      if (candidate is List) {
        list = candidate;
      }
      totalCount = (raw['count'] ??
              raw['total_results'] ??
              raw['total_count'] ??
              list.length) is num
          ? (raw['count'] ??
                  raw['total_results'] ??
                  raw['total_count'] ??
                  list.length)
              .toInt()
          : list.length;
      page = raw['page'] is num ? (raw['page'] as num).toInt() : requestedPage;
      pageSize = raw['page_size'] is num
          ? (raw['page_size'] as num).toInt()
          : requestedPageSize;
      if (raw['has_next'] is bool) {
        hasNext = raw['has_next'] as bool;
      } else if (raw['next'] != null) {
        hasNext = raw['next'].toString().isNotEmpty;
      } else {
        hasNext = (page * pageSize) < totalCount || list.length >= pageSize;
      }
    }

    final parsed = list
        .whereType<Map<String, dynamic>>()
        .map(BookingSummaryModel.fromJson)
        .toList(growable: false);

    return PaginatedBookings(
      bookings: parsed,
      page: page,
      pageSize: pageSize,
      totalCount: totalCount,
      hasNext: hasNext && parsed.isNotEmpty,
    );
  }
}

class BookingDetailModel extends BookingDetail {
  const BookingDetailModel({
    required super.id,
    required super.pnr,
    required super.status,
    required super.totalGrossFare,
    required super.discountAmount,
    required super.taxAmount,
    required super.serviceFee,
    required super.netAmount,
    super.currency,
    super.routeName,
    super.routeCode,
    super.originTerminal,
    super.originCity,
    super.destinationTerminal,
    super.destinationCity,
    super.departureTimeUtc,
    super.arrivalTimeUtc,
    super.busType,
    super.busRegistration,
    super.seats,
    super.paymentMethod,
    super.paymentStatus,
    super.receiptNumber,
    super.paidAtUtc,
    super.expiresAtUtc,
    super.createdAtUtc,
    super.totalRefunded,
  });

  factory BookingDetailModel.fromJson(Map<String, dynamic> rawJson) {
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
    final busMap = json['bus'] is Map<String, dynamic>
        ? json['bus'] as Map<String, dynamic>
        : (tripMap['bus'] is Map<String, dynamic>
            ? tripMap['bus'] as Map<String, dynamic>
            : const <String, dynamic>{});
    final fareMap = json['fare'] is Map<String, dynamic>
        ? json['fare'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final paymentMap = json['payment'] is Map<String, dynamic>
        ? json['payment'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final seatList = <BookingSeatDetail>[];
    final seatsRaw = json['seats'] ?? json['passengers'] ?? json['tickets'];
    if (seatsRaw is List) {
      for (final item in seatsRaw) {
        if (item is Map<String, dynamic>) {
          seatList.add(BookingSeatDetailModel.fromJson(item));
        }
      }
    }

    return BookingDetailModel(
      id: (json['id'] ?? '').toString(),
      pnr: (json['pnr'] ?? '').toString(),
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
            json['net_amount'] ??
                json['total_amount'] ??
                fareMap['net'] ??
                fareMap['payable'],
          ) ??
          0,
      currency: (json['currency'] ?? fareMap['currency'] ?? 'PKR').toString(),
      routeName:
          (json['route_name'] ?? routeMap['name'] ?? tripMap['route_name'] ?? '')
              .toString(),
      routeCode: (json['route_code'] ?? routeMap['code'] ?? '').toString(),
      originTerminal: (json['origin_terminal'] ??
              originMap['terminal_name'] ??
              originMap['name'] ??
              '')
          .toString(),
      originCity:
          (json['origin_city'] ?? originMap['city'] ?? '').toString(),
      destinationTerminal: (json['destination_terminal'] ??
              destMap['terminal_name'] ??
              destMap['name'] ??
              '')
          .toString(),
      destinationCity:
          (json['destination_city'] ?? destMap['city'] ?? '').toString(),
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
      busType: (json['bus_type_display'] ??
              json['bus_type'] ??
              busMap['bus_type_display'] ??
              busMap['bus_type'] ??
              '')
          .toString(),
      busRegistration: (json['bus_registration'] ??
              busMap['registration_number'] ??
              busMap['plate_number'] ??
              '')
          .toString(),
      seats: seatList,
      paymentMethod: (json['payment_method'] ??
              paymentMap['payment_method'] ??
              paymentMap['method'] ??
              'STRIPE')
          .toString()
          .toUpperCase(),
      paymentStatus:
          (json['payment_status'] ?? paymentMap['status'] ?? '')
              .toString()
              .toUpperCase(),
      receiptNumber:
          (json['receipt_number'] ?? paymentMap['receipt_number'] ?? '')
              .toString(),
      paidAtUtc: DateTimeUtils.parseUtc(
        (json['paid_at'] ?? paymentMap['paid_at'])?.toString(),
      ),
      expiresAtUtc: DateTimeUtils.parseUtc(json['expires_at']?.toString()),
      createdAtUtc: DateTimeUtils.parseUtc(
        (json['created_at'] ?? json['booked_at'])?.toString(),
      ),
      totalRefunded: CurrencyFormatter.parseAmount(
            json['total_refunded'] ?? json['refunded_amount'],
          ) ??
          0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pnr': pnr,
      'status': status,
      'total_gross_fare': totalGrossFare,
      'discount_amount': discountAmount,
      'tax_amount': taxAmount,
      'service_fee': serviceFee,
      'net_amount': netAmount,
      'currency': currency,
      'route_name': routeName,
      'route_code': routeCode,
      'origin_terminal': originTerminal,
      'origin_city': originCity,
      'destination_terminal': destinationTerminal,
      'destination_city': destinationCity,
      if (departureTimeUtc != null)
        'departure_time': departureTimeUtc!.toUtc().toIso8601String(),
      if (arrivalTimeUtc != null)
        'arrival_time': arrivalTimeUtc!.toUtc().toIso8601String(),
      'bus_type': busType,
      'bus_registration': busRegistration,
      'seats': seats
          .map(
            (s) => s is BookingSeatDetailModel
                ? s.toJson()
                : BookingSeatDetailModel(
                    seatId: s.seatId,
                    seatNumber: s.seatNumber,
                    passengerName: s.passengerName,
                    passengerGender: s.passengerGender,
                    passengerAge: s.passengerAge,
                    cnicOrId: s.cnicOrId,
                    status: s.status,
                    fare: s.fare,
                    ticketNumber: s.ticketNumber,
                  ).toJson(),
          )
          .toList(growable: false),
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'receipt_number': receiptNumber,
      if (paidAtUtc != null) 'paid_at': paidAtUtc!.toUtc().toIso8601String(),
      if (expiresAtUtc != null)
        'expires_at': expiresAtUtc!.toUtc().toIso8601String(),
      if (createdAtUtc != null)
        'created_at': createdAtUtc!.toUtc().toIso8601String(),
      'total_refunded': totalRefunded,
    };
  }
}
