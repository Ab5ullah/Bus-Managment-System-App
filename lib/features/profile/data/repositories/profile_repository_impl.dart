import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/profile/data/datasources/profile_local_datasource.dart';
import 'package:bus_app/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';
import 'package:bus_app/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._remote, this._local);

  final ProfileRemoteDataSource _remote;
  final ProfileLocalDataSource _local;

  @override
  Future<Result<UserProfile>> getProfile() async {
    try {
      final profile = await _remote.getProfile();
      await _local.cacheProfile(profile);
      return Result.success(profile);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<UserProfile>> updateProfile({
    required String fullName,
    required String gender,
    DateTime? dateOfBirth,
    String? cnicOrId,
    String? emergencyContact,
  }) async {
    try {
      final updated = await _remote.updateProfile(
        fullName: fullName,
        gender: gender,
        dateOfBirth: dateOfBirth,
        cnicOrId: cnicOrId,
        emergencyContact: emergencyContact,
      );
      await _local.cacheProfile(updated);
      return Result.success(updated);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<List<SavedPassenger>>> getSavedPassengers() async {
    try {
      final list = await _remote.getSavedPassengers();
      await _local.cacheSavedPassengers(list);
      return Result.success(list);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<List<SavedPassenger>> getCachedSavedPassengers() {
    return _local.getCachedSavedPassengers();
  }

  @override
  Future<Result<SavedPassenger>> createSavedPassenger({
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  }) async {
    try {
      final created = await _remote.createSavedPassenger(
        fullName: fullName,
        gender: gender,
        age: age,
        cnicOrId: cnicOrId,
      );
      return Result.success(created);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<SavedPassenger>> updateSavedPassenger({
    required String id,
    required String fullName,
    required String gender,
    int? age,
    String? cnicOrId,
  }) async {
    try {
      final updated = await _remote.updateSavedPassenger(
        id: id,
        fullName: fullName,
        gender: gender,
        age: age,
        cnicOrId: cnicOrId,
      );
      return Result.success(updated);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }

  @override
  Future<Result<void>> deleteSavedPassenger(String id) async {
    try {
      await _remote.deleteSavedPassenger(id);
      return const Result.success(null);
    } catch (e) {
      return Result.failure(Failure.fromException(e));
    }
  }
}
