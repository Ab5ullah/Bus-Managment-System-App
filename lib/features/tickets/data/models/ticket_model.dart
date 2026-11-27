import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/tickets/domain/entities/ticket.dart';

class TicketModel extends Ticket {
  const TicketModel({
    required super.id,
    required super.ticketNumber,
    required super.pnr,
    required super.passengerName,
    super.passengerGender,
    super.passengerAge,
    super.cnicOrId,
    required super.seatNumber,
    required super.status,
    super.qrDataUri,
    super.qrCodeBase64,
    super.qrToken,
    super.routeName,
    super.originTerminal,
    super.destinationTerminal,
    super.departureTimeUtc,
    super.arrivalTimeUtc,
    super.issuedAtUtc,
  });

  factory TicketModel.fromJson(
    Map<String, dynamic> json, {
    String fallbackPnr = '',
    String fallbackRouteName = '',
    String fallbackOrigin = '',
    String fallbackDestination = '',
    DateTime? fallbackDepartureUtc,
    DateTime? fallbackArrivalUtc,
  }) {
    final passengerMap = json['passenger'] is Map<String, dynamic>
        ? json['passenger'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final seatMap = json['seat'] is Map<String, dynamic>
        ? json['seat'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final tripMap = json['trip'] is Map<String, dynamic>
        ? json['trip'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final ageRaw = json['passenger_age'] ?? json['age'] ?? passengerMap['age'];
    final int? age = ageRaw == null
        ? null
        : (ageRaw is num ? ageRaw.toInt() : int.tryParse(ageRaw.toString()));

    final rawRoute = (json['route_name'] ??
            tripMap['route_name'] ??
            fallbackRouteName)
        .toString();

    return TicketModel(
      id: (json['id'] ?? json['ticket_id'] ?? '').toString(),
      ticketNumber:
          (json['ticket_number'] ?? json['ticket_no'] ?? '').toString(),
      pnr: (json['pnr'] ?? json['booking_pnr'] ?? fallbackPnr).toString(),
      passengerName: (json['passenger_name'] ??
              passengerMap['full_name'] ??
              passengerMap['name'] ??
              '')
          .toString(),
      passengerGender: (json['passenger_gender'] ??
              json['gender'] ??
              passengerMap['gender'] ??
              '')
          .toString()
          .toUpperCase(),
      passengerAge: age,
      cnicOrId: (json['cnic_or_id'] ??
              json['cnic_id_number'] ??
              passengerMap['cnic_id_number'] ??
              passengerMap['cnic_or_id'] ??
              '')
          .toString(),
      seatNumber: (json['seat_number'] ??
              seatMap['seat_number'] ??
              json['seat_label'] ??
              '')
          .toString(),
      status: (json['status'] ?? 'ISSUED').toString().toUpperCase(),
      qrDataUri: (json['qr_data_uri'] ?? '').toString(),
      qrCodeBase64: (json['qr_code_base64'] ?? json['qr_base64'] ?? '').toString(),
      qrToken: (json['qr_token'] ?? json['qr_payload'] ?? json['qr_data'] ?? '')
          .toString(),
      routeName: rawRoute,
      originTerminal: (json['origin_terminal'] ??
              json['origin'] ??
              tripMap['origin'] ??
              fallbackOrigin)
          .toString(),
      destinationTerminal: (json['destination_terminal'] ??
              json['destination'] ??
              tripMap['destination'] ??
              fallbackDestination)
          .toString(),
      departureTimeUtc: DateTimeUtils.parseUtc(
            (json['departure_time'] ?? tripMap['departure_time'])?.toString(),
          ) ??
          fallbackDepartureUtc,
      arrivalTimeUtc: DateTimeUtils.parseUtc(
            (json['arrival_time'] ?? tripMap['arrival_time'])?.toString(),
          ) ??
          fallbackArrivalUtc,
      issuedAtUtc: DateTimeUtils.parseUtc(
        (json['issued_at'] ?? json['created_at'])?.toString(),
      ),
    );
  }

  /// Parses list, paginated wrapper, or `{ pnr, tickets: [...] }` payload.
  static List<TicketModel> parseList(
    dynamic raw, {
    String fallbackPnr = '',
  }) {
    List<dynamic> list = const [];
    var wrapperPnr = fallbackPnr;
    var routeName = '';
    var origin = '';
    var destination = '';
    DateTime? depUtc;
    DateTime? arrUtc;

    if (raw is List) {
      list = raw;
    } else if (raw is Map<String, dynamic>) {
      wrapperPnr = (raw['pnr'] ?? raw['booking_pnr'] ?? fallbackPnr).toString();
      routeName = (raw['route_name'] ?? '').toString();
      origin = (raw['origin'] ?? raw['origin_terminal'] ?? '').toString();
      destination =
          (raw['destination'] ?? raw['destination_terminal'] ?? '').toString();
      depUtc = DateTimeUtils.parseUtc(raw['departure_time']?.toString());
      arrUtc = DateTimeUtils.parseUtc(raw['arrival_time']?.toString());

      final candidate = raw['tickets'] ?? raw['results'] ?? raw['items'];
      if (candidate is List) {
        list = candidate;
      } else if (raw.containsKey('ticket_number')) {
        list = [raw];
      }
    }

    return list
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => TicketModel.fromJson(
            item,
            fallbackPnr: wrapperPnr,
            fallbackRouteName: routeName,
            fallbackOrigin: origin,
            fallbackDestination: destination,
            fallbackDepartureUtc: depUtc,
            fallbackArrivalUtc: arrUtc,
          ),
        )
        .toList(growable: false);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ticket_number': ticketNumber,
      'pnr': pnr,
      'passenger_name': passengerName,
      'passenger_gender': passengerGender,
      if (passengerAge != null) 'passenger_age': passengerAge,
      if (cnicOrId.isNotEmpty) 'cnic_or_id': cnicOrId,
      'seat_number': seatNumber,
      'status': status,
      'qr_data_uri': qrDataUri,
      'qr_code_base64': qrCodeBase64,
      'qr_token': qrToken,
      'route_name': routeName,
      'origin_terminal': originTerminal,
      'destination_terminal': destinationTerminal,
      if (departureTimeUtc != null)
        'departure_time': departureTimeUtc!.toUtc().toIso8601String(),
      if (arrivalTimeUtc != null)
        'arrival_time': arrivalTimeUtc!.toUtc().toIso8601String(),
      if (issuedAtUtc != null)
        'issued_at': issuedAtUtc!.toUtc().toIso8601String(),
    };
  }
}
