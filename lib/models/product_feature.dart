// lib/models/product_feature.dart
import 'package:beauty_rosha/core/json_utils.dart';

/// AI-фича товара (SSOT: /api/products/detail → data.features[]).
class ProductFeature {
  /// Создаёт фичу.
  const ProductFeature({required this.text, this.description, this.icon});

  /// Парсит элемент data.features.
  factory ProductFeature.fromJson(Map<String, dynamic> json) {
    return ProductFeature(
      text: asString(json['text']) ?? '',
      description: asString(json['description']),
      icon: asString(json['icon']),
    );
  }

  /// Короткий текст (с заглавной с сервера).
  final String text;

  /// Пояснение (может быть пустым).
  final String? description;

  /// Иконка (имя/URL, опционально).
  final String? icon;
}
