import 'dart:async';

import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/app_constants.dart';

/// Retries idempotent `GET` requests up to [AppConstants.maxGetRetries] times
/// with exponential backoff on transient network or 5xx server failures.
///
/// Write requests (`POST`, `PUT`, `PATCH`, `DELETE`) are **never** auto-retried
/// (Functional Spec Section 10.1).
class RetryInterceptor extends Interceptor {
  RetryInterceptor(this._dio);

  final Dio _dio;
  static const _retryCountKey = '_getRetryCount';

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final isIdempotentRead = options.method.toUpperCase() == 'GET';
    if (!isIdempotentRead) {
      handler.next(err);
      return;
    }

    final attempt = (options.extra[_retryCountKey] as int?) ?? 0;
    if (attempt >= AppConstants.maxGetRetries || !_shouldRetry(err)) {
      handler.next(err);
      return;
    }

    final delayMs = 400 * (attempt + 1);
    await Future<void>.delayed(Duration(milliseconds: delayMs));

    options.extra[_retryCountKey] = attempt + 1;
    try {
      final response = await _dio.fetch(options);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  bool _shouldRetry(DioException err) {
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return true;
    }
    final status = err.response?.statusCode;
    return status != null && status >= 500;
  }
}
