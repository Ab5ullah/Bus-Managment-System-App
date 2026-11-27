import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/core/network/server_clock.dart';

/// Intercepts all responses to:
/// 1. Synchronize [ServerClock] from the HTTP `Date` header.
/// 2. Unwrap the standard SafarLine envelope `{success, message, data}`.
/// 3. Convert `{success: false, error: {code, message, details}}` into typed
///    [AppException] errors.
class ApiEnvelopeInterceptor extends Interceptor {
  ApiEnvelopeInterceptor(this._serverClock);

  final ServerClock _serverClock;

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _serverClock.updateFromHttpDateHeader(response.headers.value('date'));

    final body = response.data;
    if (body is Map<String, dynamic>) {
      if (body['success'] == false) {
        final exception = _mapErrorPayload(
          statusCode: response.statusCode,
          body: body,
        );
        handler.reject(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
            type: DioExceptionType.badResponse,
            error: exception,
          ),
        );
        return;
      }

      if (body.containsKey('success') &&
          body['success'] == true &&
          body.containsKey('data')) {
        final message = body['message'];
        if (message is String && message.isNotEmpty) {
          response.extra['apiMessage'] = message;
        }
        response.data = body['data'];
      }
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _serverClock.updateFromHttpDateHeader(err.response?.headers.value('date'));

    if (err.error is AppException) {
      handler.next(err);
      return;
    }

    final mapped = mapDioException(err);
    handler.next(err.copyWith(error: mapped));
  }

  static AppException mapDioException(DioException err) {
    if (err.error is AppException) {
      return err.error as AppException;
    }

    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const TimeoutException();
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
        final status = err.response?.statusCode;
        final decodedBody = _tryDecodeMap(err.response?.data);
        if (decodedBody != null) {
          return _mapErrorPayload(statusCode: status, body: decodedBody);
        }
        if (status == 401) {
          return const UnauthorizedException();
        }
        if (status == 403) {
          return const ForbiddenException();
        }
        if (status == 404) {
          return const ServerException(
            message: '',
            code: 'NOT_FOUND',
            statusCode: 404,
          );
        }
        if (status == 409) {
          return const ConflictException(
            message: 'Sorry, one or more items are no longer available.',
          );
        }
        if (status == 426) {
          return const UpgradeRequiredException();
        }
        if (status == 429) {
          return const RateLimitException();
        }
        return ServerException(
          message: '',
          code: status == 400 ? 'BAD_REQUEST' : null,
          statusCode: status,
        );
    }
  }

  static Map<String, dynamic>? _tryDecodeMap(dynamic body) {
    if (body is Map<String, dynamic>) return body;
    if (body is List<int>) {
      try {
        final decodedText = utf8.decode(body);
        if (decodedText.trimLeft().startsWith('{')) {
          final decoded = jsonDecode(decodedText);
          if (decoded is Map<String, dynamic>) return decoded;
        }
      } catch (_) {
        return null;
      }
    }
    if (body is String && body.trimLeft().startsWith('{')) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static AppException _mapErrorPayload({
    required int? statusCode,
    required Map<String, dynamic> body,
  }) {
    final errorObj = body['error'];
    String? code;
    String message = 'Something went wrong.';
    Map<String, dynamic>? details;

    if (errorObj is Map<String, dynamic>) {
      code = errorObj['code']?.toString();
      final msg = errorObj['message']?.toString();
      if (msg != null && msg.isNotEmpty) message = msg;
      if (errorObj['details'] is Map<String, dynamic>) {
        details = Map<String, dynamic>.from(
          errorObj['details'] as Map<String, dynamic>,
        );
      }
    } else {
      final msg = body['message']?.toString() ?? body['detail']?.toString();
      if (msg != null && msg.isNotEmpty) message = msg;
      code = body['code']?.toString();
    }

    return switch (statusCode) {
      401 => UnauthorizedException(
        message: message,
        code: code ?? 'UNAUTHORIZED',
        details: details,
      ),
      403 => ForbiddenException(
        message: message,
        code: code ?? 'FORBIDDEN',
        details: details,
      ),
      409 => ConflictException(
        message: message,
        code: code ?? 'CONFLICT',
        details: details,
      ),
      426 => UpgradeRequiredException(
        message: message,
        code: code ?? 'UPGRADE_REQUIRED',
        details: details,
      ),
      429 => RateLimitException(
        message: message,
        code: code ?? 'RATE_LIMITED',
        details: details,
      ),
      _ => ServerException(
        message: message,
        code: code,
        statusCode: statusCode,
        details: details,
      ),
    };
  }
}
