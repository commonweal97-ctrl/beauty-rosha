// lib/models/delivery_estimate.dart
import 'package:beauty_rosha/core/json_utils.dart';

/// Оценка доставки (город, сроки, провайдеры).
class DeliveryEstimate {
  /// Создаёт оценку.
  DeliveryEstimate({
    required this.title,
    required this.subtitle,
    required this.city,
    this.providers = const [],
    this.methods = const [],
    this.progress,
  });

  /// Парсит из JSON.
  factory DeliveryEstimate.fromJson(Map<String, dynamic> json) {
    return DeliveryEstimate(
      title: asString(json['title']) ?? '',
      subtitle: asString(json['subtitle']) ?? '',
      city: asString(json['city']) ?? '',
      providers:
          (json['providers'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      methods:
          (json['delivery_methods'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      progress: json['delivery_progress'] is Map<String, dynamic>
          ? DeliveryProgress.fromJson(
              json['delivery_progress'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  /// Заголовок («Доставка»).
  final String title;

  /// Подзаголовок (срок).
  final String subtitle;

  /// Город.
  final String city;

  /// Провайдеры (FivePost, СДЭК, …).
  final List<String> providers;

  /// Доступные способы доставки (SSOT с сервера):
  /// `pickup-store` / `pickup-point` / `courier`.
  /// Пусто — старый сервер, клиент использует fallback.
  final List<String> methods;

  /// Прогресс до бесплатной доставки (SSOT с сервера).
  /// null — старый сервер, клиент использует fallback.
  final DeliveryProgress? progress;
}

/// Прогресс до бесплатной доставки — считает сервер
/// (`estimate.delivery_progress`), Flutter только рисует
/// (правило 127: без разброса логики).
class DeliveryProgress {
  /// Создаёт прогресс.
  const DeliveryProgress({
    required this.stage,
    required this.provider,
    required this.providerLabel,
    required this.threshold,
    required this.remaining,
    required this.progress,
    required this.isFree,
  });

  /// Парсит из JSON.
  factory DeliveryProgress.fromJson(Map<String, dynamic> json) {
    return DeliveryProgress(
      stage: asString(json['stage']) ?? '',
      provider: asString(json['provider']) ?? '',
      providerLabel: asString(json['provider_label']) ?? '',
      threshold: (json['threshold'] as num?)?.toDouble() ?? 0,
      remaining: (json['remaining'] as num?)?.toDouble() ?? 0,
      progress: (json['progress'] as num?)?.toDouble() ?? 0,
      isFree: json['is_free'] == true,
    );
  }

  /// Стадия: `ozon` / `other` / `all_open`.
  final String stage;

  /// Код провайдера (`ozon` / `other` / '').
  final String provider;

  /// Лейбл провайдера («Ozon», «СДЭК, Яндекс, Почты»).
  final String providerLabel;

  /// Порог бесплатной доставки (RUB).
  final double threshold;

  /// Осталось до порога (RUB).
  final double remaining;

  /// Прогресс 0..1.
  final double progress;

  /// Всё бесплатно.
  final bool isFree;
}
