import 'dart:typed_data';

import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/tickets/domain/entities/ticket.dart';
import 'package:bus_app/features/tickets/domain/repositories/tickets_repository.dart';

class GetTicketsByBookingUseCase {
  const GetTicketsByBookingUseCase(this._repository);

  final TicketsRepository _repository;

  Future<Result<List<Ticket>>> call(String pnr) {
    return _repository.getTicketsByBooking(pnr);
  }
}

class DownloadTicketPdfUseCase {
  const DownloadTicketPdfUseCase(this._repository);

  final TicketsRepository _repository;

  Future<Result<Uint8List>> call(String ticketNumber) {
    return _repository.downloadTicketPdf(ticketNumber);
  }
}

class GetCachedTicketsUseCase {
  const GetCachedTicketsUseCase(this._repository);

  final TicketsRepository _repository;

  Future<List<Ticket>> call(String pnr) {
    return _repository.getCachedTickets(pnr);
  }
}
