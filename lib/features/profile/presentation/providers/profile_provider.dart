import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/profile/data/datasources/profile_local_datasource.dart';
import 'package:bus_app/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:bus_app/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';
import 'package:bus_app/features/profile/domain/repositories/profile_repository.dart';
import 'package:bus_app/features/profile/domain/usecases/profile_usecases.dart';

// -----------------------------------------------------------------------------
// Dependency Injection Providers
// -----------------------------------------------------------------------------

final profileRemoteDataSourceProvider = Provider<ProfileRemoteDataSource>(
  (ref) => ProfileRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final profileLocalDataSourceProvider = Provider<ProfileLocalDataSource>(
  (ref) => ProfileLocalDataSourceImpl(ref.watch(preferencesServiceProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepositoryImpl(
    ref.watch(profileRemoteDataSourceProvider),
    ref.watch(profileLocalDataSourceProvider),
  ),
);

final getProfileUseCaseProvider = Provider<GetProfileUseCase>(
  (ref) => GetProfileUseCase(ref.watch(profileRepositoryProvider)),
);

final updateProfileUseCaseProvider = Provider<UpdateProfileUseCase>(
  (ref) => UpdateProfileUseCase(ref.watch(profileRepositoryProvider)),
);

final getSavedPassengersUseCaseProvider = Provider<GetSavedPassengersUseCase>(
  (ref) => GetSavedPassengersUseCase(ref.watch(profileRepositoryProvider)),
);

final getCachedSavedPassengersUseCaseProvider =
    Provider<GetCachedSavedPassengersUseCase>(
  (ref) =>
      GetCachedSavedPassengersUseCase(ref.watch(profileRepositoryProvider)),
);

final createSavedPassengerUseCaseProvider =
    Provider<CreateSavedPassengerUseCase>(
  (ref) => CreateSavedPassengerUseCase(ref.watch(profileRepositoryProvider)),
);

final updateSavedPassengerUseCaseProvider =
    Provider<UpdateSavedPassengerUseCase>(
  (ref) => UpdateSavedPassengerUseCase(ref.watch(profileRepositoryProvider)),
);

final deleteSavedPassengerUseCaseProvider =
    Provider<DeleteSavedPassengerUseCase>(
  (ref) => DeleteSavedPassengerUseCase(ref.watch(profileRepositoryProvider)),
);

// -----------------------------------------------------------------------------
// Support Contact Launcher (Injectable for Tests)
// -----------------------------------------------------------------------------

abstract interface class SupportActionLauncher {
  Future<bool> launchPhone(String phone);
  Future<bool> launchEmail(String email, {String? subject});
}

class DeviceSupportActionLauncher implements SupportActionLauncher {
  const DeviceSupportActionLauncher();

  @override
  Future<bool> launchPhone(String phone) async {
    try {
      return await launchUrl(
        Uri(scheme: 'tel', path: phone),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> launchEmail(String email, {String? subject}) async {
    try {
      return await launchUrl(
        Uri(
          scheme: 'mailto',
          path: email,
          queryParameters: subject != null ? {'subject': subject} : null,
        ),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}

final supportActionLauncherProvider = Provider<SupportActionLauncher>(
  (ref) => const DeviceSupportActionLauncher(),
);

// -----------------------------------------------------------------------------
// Saved Passengers Controller (SCR-052)
// -----------------------------------------------------------------------------

class SavedPassengersState extends Equatable {
  const SavedPassengersState({
    this.passengers = const [],
    this.isLoading = false,
    this.isShowingCached = false,
    this.errorMessage,
  });

  final List<SavedPassenger> passengers;
  final bool isLoading;
  final bool isShowingCached;
  final String? errorMessage;

  SavedPassengersState copyWith({
    List<SavedPassenger>? passengers,
    bool? isLoading,
    bool? isShowingCached,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SavedPassengersState(
      passengers: passengers ?? this.passengers,
      isLoading: isLoading ?? this.isLoading,
      isShowingCached: isShowingCached ?? this.isShowingCached,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props =>
      [passengers, isLoading, isShowingCached, errorMessage];
}

final savedPassengersProvider =
    NotifierProvider<SavedPassengersNotifier, SavedPassengersState>(
  SavedPassengersNotifier.new,
);

class SavedPassengersNotifier extends Notifier<SavedPassengersState> {
  @override
  SavedPassengersState build() {
    ref.listen<AuthSessionState>(authSessionProvider, (prev, next) {
      if (!next.isAuthenticated) {
        state = const SavedPassengersState();
        ref.read(profileLocalDataSourceProvider).clearAll();
      } else if (prev?.isAuthenticated != true && next.isAuthenticated) {
        Future.microtask(() => load());
      }
    });

    if (ref.read(authSessionProvider).isAuthenticated) {
      Future.microtask(() => load());
      return const SavedPassengersState(isLoading: true);
    }
    return const SavedPassengersState();
  }

  Future<void> load({AppLocalizations? l10n}) async {
    if (!ref.read(authSessionProvider).isAuthenticated) {
      state = const SavedPassengersState();
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);

    final res = await ref.read(getSavedPassengersUseCaseProvider).call();
    await res.when(
      success: (list) async {
        state = state.copyWith(
          passengers: list,
          isLoading: false,
          isShowingCached: false,
          clearError: true,
        );
      },
      failure: (failure) async {
        if (failure is NetworkFailure || failure is TimeoutFailure) {
          final cached = await ref
              .read(getCachedSavedPassengersUseCaseProvider)
              .call();
          if (cached.isNotEmpty) {
            state = state.copyWith(
              passengers: cached,
              isLoading: false,
              isShowingCached: true,
              clearError: true,
            );
            return;
          }
        }
        state = state.copyWith(
          isLoading: false,
          errorMessage: l10n != null
              ? ErrorMessageMapper.resolve(failure, l10n)
              : (failure.message.isNotEmpty
                  ? failure.message
                  : 'Couldn\'t load saved passengers.'),
        );
      },
    );
  }

  void removeLocally(String id) {
    state = state.copyWith(
      passengers: state.passengers
          .where((p) => p.id != id)
          .toList(growable: false),
    );
  }
}
