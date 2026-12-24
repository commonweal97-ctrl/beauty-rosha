import 'package:beauty_rosha/core/json_utils.dart';

// lib/models/brand.dart
/// Бренд (каталог, избранное).
class Brand {
  /// Создаёт бренд.
  Brand({
    required this.name,
    required this.initials,
    this.id,
    this.logoUrl,
    this.slug,
    this.isFavorite = false,
  });

  /// Парсит из JSON (`id`, `name`, `logo_url`, `is_favorite`).
  factory Brand.fromJson(Map<String, dynamic> json) {
    return Brand(
      id: asInt(json['id']) ?? int.tryParse(json['id']?.toString() ?? ''),
      name: asString(json['name']) ?? '',
      logoUrl: asString(json['logo_url']),
      slug: asString(json['slug']),
      initials: asString(json['initials']) ?? '',
      isFavorite: asBool(json['is_favorite']) ?? false,
    );
  }

  /// ID.
  final int? id;

  /// Название.
  final String name;

  /// Логотип (URL).
  final String? logoUrl;

  /// Slug (URL-идентификатор).
  final String? slug;

  /// Инициалы (fallback).
  final String initials;

  /// В избранном.
  final bool isFavorite;
}
