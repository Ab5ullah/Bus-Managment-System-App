import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/features/tickets/data/models/ticket_model.dart';

abstract interface class TicketsRemoteDataSource {
  Future<List<TicketModel>> getTicketsByBooking(String pnr);

  Future<Uint8List> downloadTicketPdf(String ticketNumber);
}

class TicketsRemoteDataSourceImpl implements TicketsRemoteDataSource {
  TicketsRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<TicketModel>> getTicketsByBooking(String pnr) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.ticketsByBooking(pnr),
      );
      return TicketModel.parseList(response.data, fallbackPnr: pnr);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }

  @override
  Future<Uint8List> downloadTicketPdf(String ticketNumber) async {
    try {
      final response = await _dio.get<List<int>>(
        ApiEndpoints.ticketPdf(ticketNumber),
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': 'application/pdf'},
        ),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const ServerException(
          message: 'Empty PDF document received.',
          code: 'EMPTY_PDF',
        );
      }
      return data is Uint8List ? data : Uint8List.fromList(data);
    } on DioException catch (e) {
      throw ApiEnvelopeInterceptor.mapDioException(e);
    }
  }
}
