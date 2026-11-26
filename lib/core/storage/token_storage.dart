import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:bus_app/core/constants/app_constants.dart';

/// Encrypted token storage backed by [FlutterSecureStorage].
///
/// Strictly stores JWT access/refresh tokens and authenticated user snapshot.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  final FlutterSecureStorage _storage;

  Future<String?> getAccessToken() =>
      _storage.read(key: AppConstants.secureKeyAccessToken);

  Future<String?> getRefreshToken() =>
      _storage.read(key: AppConstants.secureKeyRefreshToken);

  Future<String?> getUserJson() =>
      _storage.read(key: AppConstants.secureKeyUserJson);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(
        key: AppConstants.secureKeyAccessToken,
        value: accessToken,
      ),
      _storage.write(
        key: AppConstants.secureKeyRefreshToken,
        value: refreshToken,
      ),
    ]);
  }

  Future<void> saveUserJson(String userJson) => _storage.write(
        key: AppConstants.secureKeyUserJson,
        value: userJson,
      );

  Future<bool> hasTokens() async {
    final access = await getAccessToken();
    final refresh = await getRefreshToken();
    return (access != null && access.isNotEmpty) ||
        (refresh != null && refresh.isNotEmpty);
  }

  Future<void> clearAll() async {
    await Future.wait([
      _storage.delete(key: AppConstants.secureKeyAccessToken),
      _storage.delete(key: AppConstants.secureKeyRefreshToken),
      _storage.delete(key: AppConstants.secureKeyUserJson),
    ]);
  }
}

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());
