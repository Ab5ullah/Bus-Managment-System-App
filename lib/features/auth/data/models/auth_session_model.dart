import 'package:bus_app/core/error/exceptions.dart';
import 'package:bus_app/features/auth/data/models/auth_user_model.dart';
import 'package:bus_app/features/auth/domain/entities/auth_session.dart';

class AuthSessionModel extends AuthSession {
  const AuthSessionModel({
    required super.accessToken,
    required super.refreshToken,
    required AuthUserModel super.user,
  });

  /// Supports both `[PM]` (`{tokens: {access, refresh}, user}`) and `[BP]`
  /// (`{access, refresh, user}`) shapes per Open Item O-04.
  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final tokensMap = json['tokens'] is Map<String, dynamic>
        ? json['tokens'] as Map<String, dynamic>
        : json;

    final access = tokensMap['access']?.toString() ?? '';
    final refresh = tokensMap['refresh']?.toString() ?? '';

    final userRaw = json['user'];
    if (access.isEmpty || userRaw is! Map<String, dynamic>) {
      throw const ServerException(
        message: 'Unexpected login response from server.',
        code: 'INVALID_RESPONSE',
      );
    }

    final mergedUser = Map<String, dynamic>.from(userRaw);
    final profileRaw = json['profile'];
    if (profileRaw is Map<String, dynamic>) {
      if ((mergedUser['full_name'] ?? '').toString().trim().isEmpty &&
          profileRaw['full_name'] != null) {
        mergedUser['full_name'] = profileRaw['full_name'];
      }
      if ((mergedUser['gender'] ?? '').toString().trim().isEmpty &&
          profileRaw['gender'] != null) {
        mergedUser['gender'] = profileRaw['gender'];
      }
    }

    return AuthSessionModel(
      accessToken: access,
      refreshToken: refresh,
      user: AuthUserModel.fromJson(mergedUser),
    );
  }
}
