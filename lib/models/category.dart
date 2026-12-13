import 'package:beauty_rosha/core/json_utils.dart';

// lib/models/category.dart
/// Категория каталога.
class Category {
  /// Создаёт категорию.
  Category({
    required this.id,
    required this.name,
    required this.slug,
    this.imageUrl,
    this.iconUrl,
    this.parentId,
  });

  /// Парсит из JSON (`id`, `name`, `slug`, `image_url`, `parent_id`).
  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: asInt(json['id']) ?? 0,
      name: asString(json['name']) ?? '',
      slug: asString(json['slug']) ?? '',
      imageUrl: asString(json['image_url']),
      iconUrl: asString(json['icon_url']),
      parentId: asInt(json['parent_id']),
    );
  }

  /// ID.
  final int id;

  /// Название.
  final String name;

  /// Slug (URL).
  final String slug;

  /// Картинка (WebP).
  final String? imageUrl;

  /// Иконка.
  final String? iconUrl;

  /// ID родителя.
  final int? parentId;
}
