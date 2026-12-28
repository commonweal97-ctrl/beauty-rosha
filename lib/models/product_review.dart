// lib/models/product_review.dart
import 'dart:convert';

import 'package:beauty_rosha/core/json_utils.dart';

/// Отзыв на товар.
class ProductReview {
  /// Создаёт отзыв.
  ProductReview({
    required this.id,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.createdAt,
    this.text,
    this.pros,
    this.cons,
    this.video,
    this.videoPreview,
    this.photos = const [],
    this.isPinned = false,
    this.pinnedAt,
  });

  /// Парсит отзыв из JSON.
  factory ProductReview.fromJson(Map<String, dynamic> json) {
    var photos = <String>[];
    final p = json['photos'] ?? json['images'];
    if (p is List) {
      photos = List<String>.from(p.map((ph) => ph.toString()));
    } else if (p is String && p.isNotEmpty) {
      try {
        final decoded = jsonDecode(p);
        if (decoded is List) {
          photos = List<String>.from(decoded.map((ph) => ph.toString()));
        }
      } on Exception catch (_) {}
    }

    return ProductReview(
      id: asInt(json['id']) ?? 0,
      userId: asInt(json['user_id']) ?? 0,
      userName: asString(json['user_name']) ?? 'Аноним',
      rating: asInt(json['rating']) ?? 0,
      text: asString(json['text']),
      pros: asString(json['pros']),
      cons: asString(json['cons']),
      video: asString(json['video']),
      videoPreview: asString(json['video_preview']),
      photos: photos,
      isPinned: asBool(json['is_pinned']) ?? false,
      pinnedAt: asString(json['pinned_at']),
      createdAt: asString(json['created_at']) ?? '',
    );
  }

  /// ID отзыва.
  final int id;

  /// ID пользователя.
  final int userId;

  /// Имя пользователя.
  final String userName;

  /// Оценка (1–5).
  final int rating;

  /// Текст отзыва.
  final String? text;

  /// Плюсы.
  final String? pros;

  /// Минусы.
  final String? cons;

  /// Видео (URL, .mp4).
  final String? video;

  /// Превью видео.
  final String? videoPreview;

  /// Фото (URL).
  final List<String> photos;

  /// Закреплён ли.
  final bool isPinned;

  /// Когда закреплён.
  final String? pinnedAt;

  /// Дата создания.
  final String createdAt;

  /// Имя (первое слово).
  String get firstName => userName.split(' ').first;
}
