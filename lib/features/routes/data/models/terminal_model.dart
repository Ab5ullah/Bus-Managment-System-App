import 'package:bus_app/features/routes/domain/entities/terminal.dart';

class TerminalModel extends Terminal {
  const TerminalModel({
    required super.id,
    required super.name,
    required super.code,
    required super.city,
    super.address,
    super.latitude,
    super.longitude,
  });

  factory TerminalModel.fromJson(Map<String, dynamic> json) {
    final cityRaw = json['city'];
    final city = cityRaw is Map<String, dynamic>
        ? (cityRaw['name'] ?? '').toString()
        : (cityRaw ?? json['city_name'] ?? '').toString();

    return TerminalModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? json['terminal_name'] ?? '').toString(),
      code: (json['code'] ?? json['terminal_code'] ?? '').toString(),
      city: city,
      address: (json['address'] ?? '').toString(),
      latitude: _parseDouble(json['latitude'] ?? json['lat']),
      longitude: _parseDouble(json['longitude'] ?? json['lng']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'code': code,
        'city': city,
        'address': address,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      };

  static double? _parseDouble(dynamic val) {
    if (val == null) return null;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString());
  }
}
