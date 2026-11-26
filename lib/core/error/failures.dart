import 'package:equatable/equatable.dart';
import 'package:bus_app/core/error/exceptions.dart';

/// Domain-layer failure values returned inside [Result.failure].
sealed class Failure extends Equatable {
  const Failure({
    required this.message,
    this.code,
    this.statusCode,
    this.details,
  });

  final String message;
  final String? code;
  final int? statusCode;
  final Map<String, dynamic>? details;

  /// Returns a user-friendly field error for [fieldName] if present in [details].
  String? fieldError(String fieldName) {
    final map = details;
    if (map == null || !map.containsKey(fieldName)) return null;
    final value = map[fieldName];
    if (value is List && value.isNotEmpty) {
      return value.first.toString();
    }
    if (value is String && value.isNotEmpty) {
      return value;
    }
    return null;
  }

  /// Maps a data-layer [AppException] into a domain [Failure].
  factory Failure.fromException(Object error) {
    if (error is NetworkException) {
      return NetworkFailure(message: error.message, code: error.code);
    }
    if (error is TimeoutException) {
      return TimeoutFailure(message: error.message, code: error.code);
    }
    if (error is UnauthorizedException) {
      return AuthFailure(
        message: error.message,
        code: error.code,
        statusCode: error.statusCode,
        details: error.details,
      );
    }
    if (error is ForbiddenException) {
      return PermissionFailure(
        message: error.message,
        code: error.code,
        statusCode: error.statusCode,
        details: error.details,
      );
    }
    if (error is ConflictException) {
      return ConflictFailure(
        message: error.message,
        code: error.code,
        statusCode: error.statusCode,
        details: error.details,
      );
    }
    if (error is RateLimitException) {
      return RateLimitFailure(
        message: error.message,
        code: error.code,
        statusCode: error.statusCode,
        details: error.details,
      );
    }
    if (error is UpgradeRequiredException) {
      return UpgradeRequiredFailure(
        message: error.message,
        code: error.code,
        statusCode: error.statusCode,
        details: error.details,
      );
    }
    if (error is CacheException) {
      return CacheFailure(message: error.message, code: error.code);
    }
    if (error is ServerException) {
      return ServerFailure(
        message: error.message,
        code: error.code,
        statusCode: error.statusCode,
        details: error.details,
      );
    }
    return ServerFailure(message: error.toString());
  }

  @override
  List<Object?> get props => [message, code, statusCode, details];
}

final class ServerFailure extends Failure {
  const ServerFailure({
    required super.message,
    super.code,
    super.statusCode,
    super.details,
  });
}

final class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message = 'No internet connection.',
    super.code = 'NETWORK_ERROR',
  });
}

final class TimeoutFailure extends Failure {
  const TimeoutFailure({
    super.message = 'The request took too long.',
    super.code = 'TIMEOUT',
  });
}

final class AuthFailure extends Failure {
  const AuthFailure({
    required super.message,
    super.code,
    super.statusCode,
    super.details,
  });
}

final class PermissionFailure extends Failure {
  const PermissionFailure({
    required super.message,
    super.code,
    super.statusCode,
    super.details,
  });
}

final class ConflictFailure extends Failure {
  const ConflictFailure({
    required super.message,
    super.code,
    super.statusCode,
    super.details,
  });
}

final class RateLimitFailure extends Failure {
  const RateLimitFailure({
    required super.message,
    super.code,
    super.statusCode,
    super.details,
  });
}

final class UpgradeRequiredFailure extends Failure {
  const UpgradeRequiredFailure({
    required super.message,
    super.code,
    super.statusCode,
    super.details,
  });
}

final class CacheFailure extends Failure {
  const CacheFailure({
    required super.message,
    super.code = 'CACHE_ERROR',
  });
}

final class ValidationFailure extends Failure {
  const ValidationFailure({
    required super.message,
    super.code = 'VALIDATION_ERROR',
    super.details,
  });
}
