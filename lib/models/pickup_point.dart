// lib/models/pickup_point.dart
//
// Контракт GET /api/pickup/points (FLUTTER.md 2.3):
// id, point_id, name, address, provider, lat, lng, delivery_cost_rub
// (fallback delivery_cost), original_cost_rub, delivery_days, is_free,
// schedule, phone, free_threshold_rub.
//
// Единая типизированная точка вместо inline PickupPoint в pickup_map_screen.
import 'package:beauty_rosha/core/json_utils.dart';

/// Точка самовывоза (ПВЗ) — единая модель для всех провайдеров
/// (FivePost, СДЭК, Boxberry, Ozon, постаматы).
///
/// Контракт: `GET /api/pickup/points` (FLUTTER.md 2.3).
/// Поля с fallback: `delivery_cost_rub` → `delivery_cost`,
/// `free_threshold_rub` → `free_threshold`.
class PickupPoint {
  /// Создаёт точку самовывоза.
  const PickupPoint({
    required this.id,
    required this.pointId,
    required this.name,
    required this.address,
    required this.provider,
    required this.lat,
    required this.lng,
    required this.deliveryCost,
    required this.originalCost,
    required this.deliveryDays,
    required this.isFree,
    this.schedule = '',
    this.phone = '',
    this.freeThreshold = 5000,
  });

  /// Парсит точку из JSON API (fallback-поля: `delivery_cost_rub`/`delivery_cost`,
  /// `free_threshold_rub`/`free_threshold`, `is_free` → bool).
  factory PickupPoint.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0;
      return 0;
    }

    final idRaw = json['id'] ?? json['point_id'];
    final pointIdRaw = json['point_id'] ?? json['id'];

    return PickupPoint(
      id: idRaw?.toString() ?? '',
      pointId: pointIdRaw?.toString() ?? '',
      name: (json['name'] ?? json['point_name'] ?? '').toString(),
      address: (json['address'] ?? json['point_address'] ?? '').toString(),
      provider: (json['provider'] ?? '').toString(),
      lat: parseDouble(json['lat']),
      lng: parseDouble(json['lng']),
      deliveryCost: parseDouble(
        json['delivery_cost_rub'] ?? json['delivery_cost'],
      ),
      originalCost: parseDouble(
        json['original_cost_rub'] ??
            json['original_cost'] ??
            json['delivery_cost_rub'] ??
            0,
      ),
      deliveryDays: (json['delivery_days'] ?? '').toString(),
      isFree: asBool(json['is_free']) ?? false,
      schedule: (json['schedule'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      freeThreshold: json['free_threshold_rub'] != null
          ? parseDouble(json['free_threshold_rub'])
          : (json['free_threshold'] != null
                ? parseDouble(json['free_threshold'])
                : 5000),
    );
  }

  /// Уникальный ID точки (строкой, для любого провайдера).
  final String id;

  /// ID точки у провайдера (для API выбора/деселекта).
  final String pointId;

  /// Название точки (например, «ПВЗ на Ленина»).
  final String name;

  /// Полный адрес (улица, дом, город).
  final String address;

  /// Провайдер: `fivepost`, `cdek`, `boxberry`, `ozon`, `postamat`.
  final String provider;

  /// Широта (WGS-84).
  final double lat;

  /// Долгота (WGS-84).
  final double lng;

  /// Стоимость доставки в RUB (0 — бесплатно).
  final double deliveryCost;

  /// Стоимость доставки без скидки/акции, RUB.
  final double originalCost;

  /// Срок доставки (строка, например «2-3 дня»).
  final String deliveryDays;

  /// Бесплатная доставка в эту точку (порог `freeThreshold`).
  final bool isFree;

  /// График работы (строка, например «Пн-Пт 10:00-20:00»).
  final String schedule;

  /// Телефон точки (может быть пустым).
  final String phone;

  /// Порог бесплатной доставки, RUB (по умолчанию 5000).
  final double freeThreshold;
}
