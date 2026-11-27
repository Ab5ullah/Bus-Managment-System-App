import 'dart:typed_data';

import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/tickets/domain/entities/ticket.dart';

abstract interface class TicketsRepository {
  Future<Result<List<Ticket>>> getTicketsByBooking(String pnr);

  Future<Result<Uint8List>> downloadTicketPdf(String ticketNumber);

  Future<List<Ticket>> getCachedTickets(String pnr);
}
