import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/features/bootstrap/domain/entities/bootstrap_outcome.dart';
import 'package:bus_app/features/bootstrap/domain/repositories/bootstrap_repository.dart';

class InitializeAppUseCase {
  const InitializeAppUseCase(this._repository);

  final BootstrapRepository _repository;

  Future<Result<BootstrapOutcome>> call({required String currentAppVersion}) {
    return _repository.initialize(currentAppVersion: currentAppVersion);
  }
}
