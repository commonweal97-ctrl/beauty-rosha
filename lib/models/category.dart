import 'package:beauty_rosha/core/json_utils.dart';

// lib/models/category.dart
class Category {
  final int id;
  final String name;
  final String slug;
  final String? imageUrl;
  final String? iconUrl;
  final int? parentId;

  Category({
    required this.id,
    required this.name,
    required this.slug,
    this.imageUrl,
    this.iconUrl,
    this.parentId,
  });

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
}
