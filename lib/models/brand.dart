import 'package:beauty_rosha/core/json_utils.dart';

// lib/models/brand.dart
class Brand {
  final int? id;
  final String name;
  final String? logoUrl;
  final String initials;
  final bool isFavorite;

  Brand({
    this.id,
    required this.name,
    this.logoUrl,
    required this.initials,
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
}
