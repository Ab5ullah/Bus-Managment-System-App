import 'package:equatable/equatable.dart';
import 'package:bus_app/core/config/app_config.dart';

enum BootstrapDestination {
  home,
  onboarding,
  updateRequired,
  maintenance,
}

class BootstrapOutcome extends Equatable {
  const BootstrapOutcome({
    required this.destination,
    required this.config,
    required this.isAuthenticated,
  });

  final BootstrapDestination destination;
  final AppConfig config;
  final bool isAuthenticated;

  @override
  List<Object?> get props => [destination, config, isAuthenticated];
}
