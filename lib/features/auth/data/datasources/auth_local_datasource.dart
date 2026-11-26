import 'dart:convert';

import 'package:bus_app/core/storage/token_storage.dart';
import 'package:bus_app/features/auth/data/models/auth_user_model.dart';

abstract interface class AuthLocalDataSource {
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required AuthUserModel user,
  });

  Future<AuthUserModel?> getStoredUser();
  Future<String?> getRefreshToken();
  Future<void> clearSession();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  const AuthLocalDataSourceImpl(this._tokenStorage);

  final TokenStorage _tokenStorage;

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required AuthUserModel user,
  }) async {
    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    await _tokenStorage.saveUserJson(jsonEncode(user.toJson()));
  }

  @override
  Future<AuthUserModel?> getStoredUser() async {
    final hasTokens = await _tokenStorage.hasTokens();
    if (!hasTokens) return null;
    final raw = await _tokenStorage.getUserJson();
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final user = AuthUserModel.fromJson(decoded);
        return user.isCustomerRole ? user : null;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Future<String?> getRefreshToken() => _tokenStorage.getRefreshToken();

  @override
  Future<void> clearSession() => _tokenStorage.clearAll();
}
