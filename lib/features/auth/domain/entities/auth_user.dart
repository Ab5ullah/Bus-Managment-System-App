import 'package:equatable/equatable.dart';
import 'package:bus_app/core/constants/app_constants.dart';

/// Authenticated passenger entity stored in session state.
class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.role,
    this.email,
    this.gender,
    this.isVerified = true,
  });

  final String id;
  final String fullName;
  final String phone;
  final String role;
  final String? email;
  final String? gender;
  final bool isVerified;

  /// Enforces CD-03: only customer accounts may access SafarLine Passenger.
  bool get isCustomerRole {
    final normalized = role.trim().toUpperCase();
    return normalized == AppConstants.customerRole || normalized == 'CUSTOMER';
  }

  /// Initials for avatar badges (e.g. "SK" for "Sara Khan").
  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  AuthUser copyWith({
    String? fullName,
    String? email,
    String? gender,
  }) {
    return AuthUser(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: phone,
      role: role,
      email: email ?? this.email,
      gender: gender ?? this.gender,
      isVerified: isVerified,
    );
  }

  @override
  List<Object?> get props => [
        id,
        fullName,
        phone,
        role,
        email,
        gender,
        isVerified,
      ];
}
