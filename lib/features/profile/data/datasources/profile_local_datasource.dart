import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/profile/data/models/profile_models.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';

abstract interface class ProfileLocalDataSource {
  Future<void> cacheProfile(UserProfile profile);

  Future<UserProfile?> getCachedProfile();

  Future<void> cacheSavedPassengers(List<SavedPassenger> list);

  Future<List<SavedPassenger>> getCachedSavedPassengers();

  Future<void> clearAll();
}

class ProfileLocalDataSourceImpl implements ProfileLocalDataSource {
  ProfileLocalDataSourceImpl(this._prefs);

  static const String _profileKey = 'safarline_cached_profile';
  static const String _passengersKey = 'safarline_cached_saved_passengers';

  final PreferencesService _prefs;

  @override
  Future<void> cacheProfile(UserProfile profile) async {
    final model = profile is UserProfileModel
        ? profile
        : UserProfileModel(
            id: profile.id,
            fullName: profile.fullName,
            phone: profile.phone,
            email: profile.email,
            gender: profile.gender,
            dateOfBirth: profile.dateOfBirth,
            cnicOrId: profile.cnicOrId,
            emergencyContact: profile.emergencyContact,
            role: profile.role,
          );
    await _prefs.setJsonCache(_profileKey, model.toJson());
  }

  @override
  Future<UserProfile?> getCachedProfile() async {
    final raw = _prefs.getJsonCache(_profileKey);
    if (raw is! Map<String, dynamic> || raw.isEmpty) return null;
    return UserProfileModel.fromJson(raw);
  }

  @override
  Future<void> cacheSavedPassengers(List<SavedPassenger> list) async {
    final encoded = list
        .map(
          (p) => (p is SavedPassengerModel
                  ? p
                  : SavedPassengerModel(
                      id: p.id,
                      fullName: p.fullName,
                      gender: p.gender,
                      age: p.age,
                      cnicOrId: p.cnicOrId,
                    ))
              .toJson(),
        )
        .toList(growable: false);
    await _prefs.setJsonCache(_passengersKey, encoded);
  }

  @override
  Future<List<SavedPassenger>> getCachedSavedPassengers() async {
    final raw = _prefs.getJsonCache(_passengersKey);
    if (raw == null) return const [];
    return SavedPassengerModel.parseList(raw);
  }

  @override
  Future<void> clearAll() async {
    await _prefs.setJsonCache(_profileKey, const <String, dynamic>{});
    await _prefs.setJsonCache(_passengersKey, const <dynamic>[]);
  }
}
