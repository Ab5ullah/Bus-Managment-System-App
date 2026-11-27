import 'package:equatable/equatable.dart';
import 'package:bus_app/features/auth/domain/entities/auth_user.dart';

/// Authenticated passenger profile (`SCR-050`, `SCR-051`).
/// Falls back to session [AuthUser] fields when backend omits phone/email (`O-16`).
class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.fullName,
    this.phone = '',
    this.email,
    this.gender = 'MALE',
    this.dateOfBirth,
    this.cnicOrId = '',
    this.emergencyContact = '',
    this.role = 'PASSENGER',
  });

  final String id;
  final String fullName;
  final String phone;
  final String? email;
  final String gender;
  final DateTime? dateOfBirth;
  final String cnicOrId;
  final String emergencyContact;
  final String role;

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

  UserProfile mergeSessionUser(AuthUser? user) {
    if (user == null) return this;
    return UserProfile(
      id: id.isNotEmpty ? id : user.id,
      fullName: fullName.isNotEmpty ? fullName : user.fullName,
      phone: phone.isNotEmpty ? phone : user.phone,
      email: (email != null && email!.isNotEmpty) ? email : user.email,
      gender: gender.isNotEmpty ? gender : (user.gender ?? 'MALE'),
      dateOfBirth: dateOfBirth,
      cnicOrId: cnicOrId,
      emergencyContact: emergencyContact,
      role: role.isNotEmpty ? role : user.role,
    );
  }

  @override
  List<Object?> get props => [
        id,
        fullName,
        phone,
        email,
        gender,
        dateOfBirth,
        cnicOrId,
        emergencyContact,
        role,
      ];
}

/// Companion record used in `SCR-052`, `SCR-053`, and `SCR-031` autofill.
class SavedPassenger extends Equatable {
  const SavedPassenger({
    required this.id,
    required this.fullName,
    required this.gender,
    this.age,
    this.cnicOrId = '',
  });

  final String id;
  final String fullName;
  final String gender;
  final int? age;
  final String cnicOrId;

  @override
  List<Object?> get props => [id, fullName, gender, age, cnicOrId];
}
