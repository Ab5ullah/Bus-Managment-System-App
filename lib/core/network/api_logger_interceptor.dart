import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Debug-only HTTP logger printing full API requests, status codes, and JSON
/// responses line-by-line so Android Logcat never truncates payloads.
class ApiLoggerInterceptor extends Interceptor {
  const ApiLoggerInterceptor();

  static const _prettyJson = JsonEncoder.withIndent('  ');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint('--> [API REQ] ${options.method} ${options.uri}');
      final hasAuth = options.headers.containsKey('Authorization');
      if (hasAuth) {
        debugPrint('    Header: Authorization: Bearer <token>');
      }
      if (options.data != null) {
        _printBlock('    Body:', _sanitizeAndFormat(options.data));
      }
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '<-- [API RES ${response.statusCode}] '
        '${response.requestOptions.method} ${response.requestOptions.uri}',
      );
      if (response.data != null) {
        _printBlock('    Data:', _formatPayload(response.data));
      }
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '<-- [API ERR ${err.response?.statusCode ?? err.type.name}] '
        '${err.requestOptions.method} ${err.requestOptions.uri}',
      );
      final data = err.response?.data;
      if (data != null) {
        _printBlock('    ErrorBody:', _formatPayload(data));
      } else if (err.message != null) {
        debugPrint('    Message: ${err.message}');
      }
    }
    handler.next(err);
  }

  static String _sanitizeAndFormat(dynamic data) {
    if (data is Map) {
      final copy = Map<String, dynamic>.from(data);
      for (final key in ['password', 'new_password', 'refresh']) {
        if (copy.containsKey(key)) copy[key] = '***';
      }
      return _formatPayload(copy);
    }
    return _formatPayload(data);
  }

  static String _formatPayload(dynamic data) {
    if (data is Map || data is List) {
      try {
        return _prettyJson.convert(data);
      } catch (_) {
        return data.toString();
      }
    }
    return data.toString();
  }

  static void _printBlock(String prefix, String text) {
    debugPrint(prefix);
    for (final line in const LineSplitter().convert(text)) {
      debugPrint('    $line');
    }
  }
}
