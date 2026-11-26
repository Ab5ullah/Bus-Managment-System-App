import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/constants/api_endpoints.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/network/api_envelope_interceptor.dart';
import 'package:bus_app/core/network/api_logger_interceptor.dart';
import 'package:bus_app/core/network/auth_interceptor.dart';
import 'package:bus_app/core/network/retry_interceptor.dart';
import 'package:bus_app/core/network/server_clock.dart';
import 'package:bus_app/core/storage/token_storage.dart';

/// Broadcasts session-expiration events triggered when token refresh fails.
final sessionExpiredControllerProvider =
    Provider<StreamController<void>>((ref) {
  final controller = StreamController<void>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

final sessionExpiredStreamProvider = StreamProvider<void>(
  (ref) => ref.watch(sessionExpiredControllerProvider).stream,
);

/// Configured application-wide [Dio] client with auth refresh, GET retry,
/// server clock sync, and JSON envelope unwrapping.
final dioProvider = Provider<Dio>((ref) {
  final baseOptions = BaseOptions(
    baseUrl: ApiEndpoints.baseUrl,
    connectTimeout: AppConstants.connectTimeout,
    receiveTimeout: AppConstants.receiveTimeout,
    sendTimeout: AppConstants.sendTimeout,
    contentType: Headers.jsonContentType,
    headers: const {
      'Accept': 'application/json',
    },
  );

  final dio = Dio(baseOptions);
  final refreshDio = Dio(baseOptions);
  final serverClock = ref.watch(serverClockProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);
  final sessionExpiredController = ref.watch(sessionExpiredControllerProvider);

  if (kDebugMode) {
    refreshDio.interceptors.add(const ApiLoggerInterceptor());
  }
  refreshDio.interceptors.add(ApiEnvelopeInterceptor(serverClock));

  dio.interceptors.addAll([
    AuthInterceptor(
      tokenStorage: tokenStorage,
      refreshDio: refreshDio,
      onSessionExpired: () => sessionExpiredController.add(null),
    ),
    RetryInterceptor(dio),
    if (kDebugMode) const ApiLoggerInterceptor(),
    ApiEnvelopeInterceptor(serverClock),
  ]);

  return dio;
});
