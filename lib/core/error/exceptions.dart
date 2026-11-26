/// Typed exceptions thrown in the data layer and converted to [Failure]s
/// at repository boundaries.
sealed class AppException implements Exception {
  const AppException({
    required this.message,
    this.code,
    this.statusCode,
    this.details,
  });

  final String message;
  final String? code;
  final int? statusCode;
  final Map<String, dynamic>? details;

  @override
  String toString() =>
      '$runtimeType(code: $code, statusCode: $statusCode, message: $message)';
}

final class ServerException extends AppException {
  const ServerException({
    required super.message,
    super.code,
    super.statusCode,
    super.details,
  });
}

final class NetworkException extends AppException {
  const NetworkException({
    super.message = 'No internet connection.',
    super.code = 'NETWORK_ERROR',
  });
}

final class TimeoutException extends AppException {
  const TimeoutException({
    super.message = 'The request took too long.',
    super.code = 'TIMEOUT',
  });
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException({
    super.message = 'Your session has expired.',
    super.code = 'UNAUTHORIZED',
    super.statusCode = 401,
    super.details,
  });
}

final class ForbiddenException extends AppException {
  const ForbiddenException({
    super.message = 'You do not have permission to perform this action.',
    super.code = 'FORBIDDEN',
    super.statusCode = 403,
    super.details,
  });
}

final class ConflictException extends AppException {
  const ConflictException({
    required super.message,
    super.code = 'CONFLICT',
    super.statusCode = 409,
    super.details,
  });
}

final class RateLimitException extends AppException {
  const RateLimitException({
    super.message = 'Too many requests. Please wait a moment.',
    super.code = 'RATE_LIMITED',
    super.statusCode = 429,
    super.details,
  });
}

final class UpgradeRequiredException extends AppException {
  const UpgradeRequiredException({
    super.message = 'Please update SafarLine to continue.',
    super.code = 'UPGRADE_REQUIRED',
    super.statusCode = 426,
    super.details,
  });
}

final class CacheException extends AppException {
  const CacheException({
    super.message = 'Unable to access local cache.',
    super.code = 'CACHE_ERROR',
  });
}
