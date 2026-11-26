import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/core/network/server_clock.dart';
import 'package:flutter/material.dart';

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

void main() {
  group('ApiEnvelopeInterceptor', () {
    test('unwraps {success: true, data: ...} and syncs ServerClock', () async {
      final clock = ServerClock();
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
      dio.interceptors.add(ApiEnvelopeInterceptor(clock));
      dio.httpClientAdapter = _StubHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {'currency': 'PKR'},
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            'date': ['Thu, 26 Nov 2026 10:00:00 GMT'],
          },
        );
      });

      final response = await dio.get<dynamic>('/api/app-config/');
      expect(response.data, {'currency': 'PKR'});
      expect(response.extra['apiMessage'], 'OK');
      expect(clock.offset, isNotNull);
    });

    test('maps {success: false, error: ...} HTTP 409 to ConflictException',
        () async {
      final clock = ServerClock();
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
      dio.interceptors.add(ApiEnvelopeInterceptor(clock));
      dio.httpClientAdapter = _StubHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': false,
            'error': {
              'code': 'SEAT_ALREADY_LOCKED',
              'message': 'Seat 1A was just taken.',
            },
          }),
          409,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      expect(
        () => dio.post<dynamic>('/api/bookings/lock-seats/'),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'mapped error',
            isA<ConflictException>().having(
              (c) => c.code,
              'code',
              'SEAT_ALREADY_LOCKED',
            ),
          ),
        ),
      );
    });

    test('never leaks raw Dio message on HTML 400 response', () async {
      final clock = ServerClock();
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
      dio.interceptors.add(ApiEnvelopeInterceptor(clock));
      dio.httpClientAdapter = _StubHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          '<html><body><h1>400 Bad Request</h1></body></html>',
          400,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        );
      });

      try {
        await dio.get<dynamic>('/api/app-config/');
        fail('Expected DioException');
      } on DioException catch (e) {
        final appEx = ApiEnvelopeInterceptor.mapDioException(e);
        expect(appEx, isA<ServerException>());
        expect(appEx.message, isEmpty);

        final resolved = ErrorMessageMapper.resolve(
          Failure.fromException(appEx),
          const AppLocalizations(Locale('en')),
        );
        expect(resolved, isNot(contains('validateStatus')));
        expect(resolved, 'Something went wrong on our side. Please try again.');
      }
    });
  });
}
