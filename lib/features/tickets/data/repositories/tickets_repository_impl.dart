import 'dart:typed_data';

import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/tickets/data/datasources/tickets_local_datasource.dart';
import 'package:bus_app/features/tickets/data/datasources/tickets_remote_datasource.dart';
import 'package:bus_app/features/tickets/domain/entities/ticket.dart';
import 'package:bus_app/features/tickets/domain/repositories/tickets_repository.dart';

class TicketsRepositoryImpl implements TicketsRepository {
  TicketsRepositoryImpl(this._remote, this._local);

  final TicketsRemoteDataSource _remote;
  final TicketsLocalDataSource _local;

  @override
  Future<Result<List<Ticket>>> getTicketsByBooking(String pnr) async {
    try {
      final tickets = await _remote.getTicketsByBooking(pnr);
      await _local.cacheTickets(pnr, tickets);
      return Result.success(tickets);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<Uint8List>> downloadTicketPdf(String ticketNumber) async {
    try {
      final bytes = await _remote.downloadTicketPdf(ticketNumber);
      return Result.success(bytes);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<List<Ticket>> getCachedTickets(String pnr) {
    return _local.getCachedTickets(pnr);
  }
}
