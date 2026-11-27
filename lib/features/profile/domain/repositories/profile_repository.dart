import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';

abstract interface class ProfileRepository {
  Future<Result<UserProfile>> getProfile();

  Future<Result<UserProfile>> updateProfile({
    required String fullName,
    required String gender,
    DateTime? dateOfBirth,
    String? cnicOrId,
    String? emergencyContact,
  });

  Future<Result<List<SavedPassenger>>> getSavedPassengers();

  Future<List<SavedPassenger>> getCachedSavedPassengers();

  Future<Result<SavedPassenger>> createSavedPassenger({
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  });

  Future<Result<SavedPassenger>> updateSavedPassenger({
    required String id,
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  });

  Future<Result<void>> deleteSavedPassenger(String id);
}
