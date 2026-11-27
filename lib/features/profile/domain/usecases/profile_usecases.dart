import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';
import 'package:bus_app/features/profile/domain/repositories/profile_repository.dart';

class GetProfileUseCase {
  const GetProfileUseCase(this._repository);
  final ProfileRepository _repository;

  Future<Result<UserProfile>> call() => _repository.getProfile();
}

class UpdateProfileUseCase {
  const UpdateProfileUseCase(this._repository);
  final ProfileRepository _repository;

  Future<Result<UserProfile>> call({
    required String fullName,
    required String gender,
    DateTime? dateOfBirth,
    String? cnicOrId,
    String? emergencyContact,
  }) {
    return _repository.updateProfile(
      fullName: fullName,
      gender: gender,
      dateOfBirth: dateOfBirth,
      cnicOrId: cnicOrId,
      emergencyContact: emergencyContact,
    );
  }
}

class GetSavedPassengersUseCase {
  const GetSavedPassengersUseCase(this._repository);
  final ProfileRepository _repository;

  Future<Result<List<SavedPassenger>>> call() =>
      _repository.getSavedPassengers();
}

class GetCachedSavedPassengersUseCase {
  const GetCachedSavedPassengersUseCase(this._repository);
  final ProfileRepository _repository;

  Future<List<SavedPassenger>> call() =>
      _repository.getCachedSavedPassengers();
}

class CreateSavedPassengerUseCase {
  const CreateSavedPassengerUseCase(this._repository);
  final ProfileRepository _repository;

  Future<Result<SavedPassenger>> call({
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  }) {
    return _repository.createSavedPassenger(
      fullName: fullName,
      gender: gender,
      age: age,
      cnicOrId: cnicOrId,
    );
  }
}

class UpdateSavedPassengerUseCase {
  const UpdateSavedPassengerUseCase(this._repository);
  final ProfileRepository _repository;

  Future<Result<SavedPassenger>> call({
    required String id,
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  }) {
    return _repository.updateSavedPassenger(
      id: id,
      fullName: fullName,
      gender: gender,
      age: age,
      cnicOrId: cnicOrId,
    );
  }
}

class DeleteSavedPassengerUseCase {
  const DeleteSavedPassengerUseCase(this._repository);
  final ProfileRepository _repository;

  Future<Result<void>> call(String id) =>
      _repository.deleteSavedPassenger(id);
}
