import 'package:equatable/equatable.dart';

class Terminal extends Equatable {
  const Terminal({
    required this.id,
    required this.name,
    required this.code,
    required this.city,
    this.address = '',
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String code;
  final String city;
  final String address;
  final double? latitude;
  final double? longitude;

  bool get hasCoordinates => latitude != null && longitude != null;

  @override
  List<Object?> get props => [
        id,
        name,
        code,
        city,
        address,
        latitude,
        longitude,
      ];
}
