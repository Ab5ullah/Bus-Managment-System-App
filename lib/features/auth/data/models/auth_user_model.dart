import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/features/auth/domain/entities/auth_user.dart';

class AuthUserModel extends AuthUser {
  const AuthUserModel({
    required super.id,
    required super.fullName,
    required super.phone,
    required super.role,
    super.email,
    super.gender,
    super.isVerified,
  });

  factory AuthUserModel.fromJson(Map<String, dynamic> json) {
    final emailRaw = json['email']?.toString().trim();
    final genderRaw = json['gender']?.toString().trim();

    return AuthUserModel(
      id: (json['id'] ?? json['user_id'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['name'] ?? '').toString(),
      phone: (json['phone'] ?? json['phone_number'] ?? '').toString(),
      role: (json['role'] ?? AppConstants.customerRole).toString(),
      email: (emailRaw == null || emailRaw.isEmpty) ? null : emailRaw,
      gender: (genderRaw == null || genderRaw.isEmpty) ? null : genderRaw,
      isVerified: _parseBool(
        json['is_verified'] ?? json['phone_verified'],
        true,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'phone': phone,
        'role': role,
        if (email != null) 'email': email,
        if (gender != null) 'gender': gender,
        'is_verified': isVerified,
      };

  static bool _parseBool(dynamic val, bool fallback) {
    if (val is bool) return val;
    if (val is String) {
      if (val.toLowerCase() == 'true') return true;
      if (val.toLowerCase() == 'false') return false;
    }
    return fallback;
  }
}
