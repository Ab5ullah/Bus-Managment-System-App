import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Boarding pass / e-ticket issued after a booking is confirmed.
class Ticket extends Equatable {
  const Ticket({
    required this.id,
    required this.ticketNumber,
    required this.pnr,
    required this.passengerName,
    this.passengerGender = '',
    this.passengerAge,
    this.cnicOrId = '',
    required this.seatNumber,
    required this.status,
    this.qrDataUri = '',
    this.qrCodeBase64 = '',
    this.qrToken = '',
    this.routeName = '',
    this.originTerminal = '',
    this.destinationTerminal = '',
    this.departureTimeUtc,
    this.arrivalTimeUtc,
    this.issuedAtUtc,
  });

  final String id;
  final String ticketNumber;
  final String pnr;
  final String passengerName;
  final String passengerGender;
  final int? passengerAge;
  final String cnicOrId;
  final String seatNumber;
  final String status;
  final String qrDataUri;
  final String qrCodeBase64;
  final String qrToken;
  final String routeName;
  final String originTerminal;
  final String destinationTerminal;
  final DateTime? departureTimeUtc;
  final DateTime? arrivalTimeUtc;
  final DateTime? issuedAtUtc;

  bool get isCancelled {
    final normalized = status.trim().toUpperCase();
    return normalized == 'CANCELLED' || normalized == 'REFUNDED';
  }

  /// Decodes PNG/raster bytes from `qr_data_uri` or `qr_code_base64` per O-14.
  /// Returns `null` when unavailable or invalid so callers can fall back to
  /// rendering [qrToken] with `qr_flutter`.
  Uint8List? tryDecodeQrBytes() {
    final raw = qrDataUri.trim().isNotEmpty ? qrDataUri.trim() : qrCodeBase64.trim();
    if (raw.isEmpty) return null;

    var payload = raw;
    final commaIdx = payload.indexOf(',');
    if (payload.startsWith('data:') && commaIdx != -1) {
      payload = payload.substring(commaIdx + 1);
    }
    payload = payload.replaceAll(RegExp(r'\s+'), '');
    if (payload.isEmpty) return null;

    try {
      final bytes = base64Decode(payload);
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  List<Object?> get props => [
        id,
        ticketNumber,
        pnr,
        passengerName,
        passengerGender,
        passengerAge,
        cnicOrId,
        seatNumber,
        status,
        qrDataUri,
        qrCodeBase64,
        qrToken,
        routeName,
        originTerminal,
        destinationTerminal,
        departureTimeUtc,
        arrivalTimeUtc,
        issuedAtUtc,
      ];
}
