import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.id,
    required super.fullName,
    super.phone,
    super.email,
    super.gender,
    super.dateOfBirth,
    super.cnicOrId,
    super.emergencyContact,
    super.role,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> rawJson) {
    final json = rawJson['profile'] is Map<String, dynamic>
        ? rawJson['profile'] as Map<String, dynamic>
        : rawJson;
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final dobRaw =
        (json['date_of_birth'] ?? json['dob'] ?? userMap['date_of_birth'])
            ?.toString()
            .trim();
    final dob = (dobRaw == null || dobRaw.isEmpty)
        ? null
        : DateTime.tryParse(dobRaw);

    final emailRaw = (json['email'] ?? userMap['email'])?.toString().trim();

    return UserProfileModel(
      id: (json['id'] ?? userMap['id'] ?? '').toString(),
      fullName: (json['full_name'] ??
              json['name'] ??
              userMap['full_name'] ??
              '')
          .toString(),
      phone: (json['phone'] ??
              json['phone_number'] ??
              userMap['phone'] ??
              userMap['phone_number'] ??
              '')
          .toString(),
      email: (emailRaw == null || emailRaw.isEmpty) ? null : emailRaw,
      gender: (json['gender'] ?? userMap['gender'] ?? 'MALE')
          .toString()
          .toUpperCase(),
      dateOfBirth: dob,
      cnicOrId: (json['cnic_id_number'] ??
              json['cnic_or_id'] ??
              json['cnic_number'] ??
              json['cnic'] ??
              '')
          .toString(),
      emergencyContact: (json['emergency_contact'] ??
              json['emergency_phone'] ??
              '')
          .toString(),
      role: (json['role'] ?? userMap['role'] ?? 'PASSENGER').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'phone': phone,
      if (email != null) 'email': email,
      'gender': gender,
      if (dateOfBirth != null)
        'date_of_birth': DateTimeUtils.formatApiDate(dateOfBirth!),
      'cnic_id_number': cnicOrId,
      'emergency_contact': emergencyContact,
      'role': role,
    };
  }
}

class SavedPassengerModel extends SavedPassenger {
  const SavedPassengerModel({
    required super.id,
    required super.fullName,
    required super.gender,
    super.age,
    super.cnicOrId,
  });

  factory SavedPassengerModel.fromJson(Map<String, dynamic> rawJson) {
    final json = rawJson['passenger'] is Map<String, dynamic>
        ? rawJson['passenger'] as Map<String, dynamic>
        : (rawJson['saved_passenger'] is Map<String, dynamic>
            ? rawJson['saved_passenger'] as Map<String, dynamic>
            : rawJson);

    final ageRaw = json['age'];
    final int? age = ageRaw == null
        ? null
        : (ageRaw is num ? ageRaw.toInt() : int.tryParse(ageRaw.toString()));

    return SavedPassengerModel(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['name'] ?? '').toString(),
      gender: (json['gender'] ?? 'MALE').toString().toUpperCase(),
      age: age,
      cnicOrId: (json['cnic_id_number'] ??
              json['cnic_or_id'] ??
              json['cnic_number'] ??
              json['cnic'] ??
              '')
          .toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'gender': gender,
      if (age != null) 'age': age,
      'cnic_id_number': cnicOrId,
    };
  }

  static List<SavedPassengerModel> parseList(dynamic raw) {
    List<dynamic> list = const [];
    if (raw is List) {
      list = raw;
    } else if (raw is Map<String, dynamic>) {
      final candidate =
          raw['results'] ?? raw['saved_passengers'] ?? raw['passengers'];
      if (candidate is List) {
        list = candidate;
      }
    }
    return list
        .whereType<Map<String, dynamic>>()
        .map(SavedPassengerModel.fromJson)
        .toList(growable: false);
  }
}
