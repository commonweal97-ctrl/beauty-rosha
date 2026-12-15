// lib/models/tracking_data.dart
//
// Модель ответа /api/orders/track (сервер: OrderQueryController::track).
// Поля: provider, history[], tracking_url, estimated_delivery_date,
// + extra: cdek_number | tracking_number.

import 'package:beauty_rosha/core/json_utils.dart';

/// Событие истории трекинга (date, time, title, city).
class TrackingEvent {
  /// Создаёт событие.
  const TrackingEvent({
    required this.date,
    required this.time,
    required this.title,
    required this.city,
  });

  /// Из JSON (терпимо к типам).
  factory TrackingEvent.fromJson(Map<String, dynamic> json) {
    return TrackingEvent(
      date: asString(json['date']) ?? '',
      time: asString(json['time']) ?? '',
      title: asString(json['title']) ?? '',
      city: asString(json['city']) ?? '',
    );
  }

  /// Дата (строка, как отдал провайдер).
  final String date;

  /// Время.
  final String time;

  /// Заголовок статуса.
  final String title;

  /// Город.
  final String city;

  /// В JSON.
  Map<String, dynamic> toJson() => {
    'date': date,
    'time': time,
    'title': title,
    'city': city,
  };
}

/// Данные трекинга заказа.
class TrackingData {
  /// Создаёт данные трекинга.
  const TrackingData({
    required this.provider,
    required this.history,
    this.trackingUrl,
    this.estimatedDeliveryDate,
    this.cdekNumber,
    this.trackingNumber,
  });

  /// Из JSON ответа /api/orders/track.
  factory TrackingData.fromJson(Map<String, dynamic> json) {
    final historyRaw = json['history'];
    final history = historyRaw is List
        ? historyRaw
              .whereType<Map<dynamic, dynamic>>()
              .map((m) => TrackingEvent.fromJson(Map<String, dynamic>.from(m)))
              .toList()
        : <TrackingEvent>[];
    return TrackingData(
      provider: asString(json['provider']) ?? '',
      history: history,
      trackingUrl: asString(json['tracking_url']),
      estimatedDeliveryDate: asString(json['estimated_delivery_date']),
      cdekNumber: asString(json['cdek_number']),
      trackingNumber: asString(json['tracking_number']),
    );
  }

  /// Провайдер доставки (cdek/russian_post/ozon/fivepost/yandex).
  final String provider;

  /// История статусов.
  final List<TrackingEvent> history;

  /// URL трекинга (сервер).
  final String? trackingUrl;

  /// Ожидаемая дата доставки.
  final String? estimatedDeliveryDate;

  /// Номер СДЭК (extra).
  final String? cdekNumber;

  /// Трек-номер Почты России (extra).
  final String? trackingNumber;

  /// В JSON.
  Map<String, dynamic> toJson() => {
    'provider': provider,
    'history': history.map((e) => e.toJson()).toList(),
    'tracking_url': trackingUrl,
    'estimated_delivery_date': estimatedDeliveryDate,
    'cdek_number': cdekNumber,
    'tracking_number': trackingNumber,
  };
}
