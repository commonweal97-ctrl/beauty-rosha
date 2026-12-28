// lib/models/info_notes.dart
import 'package:beauty_rosha/core/json_utils.dart';

/// SSOT текстов/картинок info-попапов (feature / original).
/// Источник: app/Config/info_notes.php → data.info_notes.
class InfoNotes {
  /// Создаёт SSOT-заметки.
  const InfoNotes({
    this.featureNote,
    this.featureImage,
    this.originalTitle,
    this.originalDesc,
    this.originalImage,
    this.originalBadgeIcon,
  });

  /// Парсит data.info_notes.
  factory InfoNotes.fromJson(Map<String, dynamic> json) {
    final feature = asMap(json['feature']) ?? const <String, dynamic>{};
    final original = asMap(json['original']) ?? const <String, dynamic>{};
    return InfoNotes(
      featureNote: asString(feature['note']),
      featureImage: asString(feature['image']),
      originalTitle: asString(original['title']),
      originalDesc: asString(original['desc']),
      originalImage: asString(original['image']),
      originalBadgeIcon: asString(original['badge_icon']),
    );
  }

  /// AI-примечание (если description фичи пуст).
  final String? featureNote;

  /// Картинка попапа AI-фичи.
  final String? featureImage;

  /// Заголовок попапа «Оригинальный товар».
  final String? originalTitle;

  /// Текст попапа «Оригинальный товар».
  final String? originalDesc;

  /// Картинка попапа «Оригинальный товар».
  final String? originalImage;

  /// Иконка бейджа «Оригинал» (SVG URL, SSOT сервера).
  final String? originalBadgeIcon;
}
