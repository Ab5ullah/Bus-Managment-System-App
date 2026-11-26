import 'dart:async';

import 'package:dio/dio.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/storage/token_storage.dart';

/// Attaches `Authorization: Bearer <access>` to protected requests and
/// performs a single-flight token refresh on `401` responses.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._tokenStorage,
    required this._refreshDio,
    required this._onSessionExpired,
  });

  final TokenStorage _tokenStorage;
  final Dio _refreshDio;
  final void Function() _onSessionExpired;

  Completer<String?>? _refreshCompleter;

  static const _retryFlag = '_authRetried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!ApiEndpoints.publicAuthEndpoints.contains(options.path)) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final request = err.requestOptions;
    final alreadyRetried = request.extra[_retryFlag] == true;
    final isPublicAuth = ApiEndpoints.publicAuthEndpoints.contains(request.path);

    if (statusCode != 401 || alreadyRetried || isPublicAuth) {
      handler.next(err);
      return;
    }

    final existingToken = await _tokenStorage.getRefreshToken();
    if (existingToken == null || existingToken.isEmpty) {
      handler.next(err);
      return;
    }

    final newAccessToken = await _refreshSingleFlight();
    if (newAccessToken == null || newAccessToken.isEmpty) {
      await _tokenStorage.clearAll();
      _onSessionExpired();
      handler.next(err);
      return;
    }

    try {
      request.extra[_retryFlag] = true;
      request.headers['Authorization'] = 'Bearer $newAccessToken';
      final response = await _refreshDio.fetch(request);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  Future<String?> _refreshSingleFlight() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        completer.complete(null);
        return null;
      }

      final response = await _refreshDio.post<dynamic>(
        ApiEndpoints.refreshToken,
        data: {'refresh': refreshToken},
      );

      final parsed = _extractTokens(response.data);
      if (parsed == null) {
        completer.complete(null);
        return null;
      }

      await _tokenStorage.saveTokens(
        accessToken: parsed.$1,
        refreshToken: parsed.$2.isNotEmpty ? parsed.$2 : refreshToken,
      );
      completer.complete(parsed.$1);
      return parsed.$1;
    } catch (_) {
      completer.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  /// Handles both `{data: {access, refresh}}` envelope and bare `{access, refresh}`
  /// per Functional Spec Section 14 (`[PM]` vs `[BP]`).
  static (String, String)? _extractTokens(dynamic raw) {
    if (raw is! Map<String, dynamic>) return null;
    final payload = raw['data'] is Map<String, dynamic>
        ? raw['data'] as Map<String, dynamic>
        : raw;

    final access = payload['access']?.toString();
    if (access == null || access.isEmpty) return null;
    final refresh = payload['refresh']?.toString() ?? '';
    return (access, refresh);
  }
}
