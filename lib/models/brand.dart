import 'package:beauty_rosha/core/json_utils.dart';

// lib/models/brand.dart
class Brand {
  Brand({
    required this.name,
    required this.initials,
    this.id,
    this.logoUrl,
    this.isFavorite = false,
  });

  factory Brand.fromJson(Map<String, dynamic> json) {
    return Brand(
      id: asInt(json['id']) ?? int.tryParse(json['id']?.toString() ?? ''),
      name: asString(json['name']) ?? '',
      logoUrl: asString(json['logo_url']),
      initials: asString(json['initials']) ?? '',
      isFavorite: asBool(json['is_favorite']) ?? false,
    );
  }
  final int? id;
  final String name;
  final String? logoUrl;
  final String initials;
  final bool isFavorite;
}
