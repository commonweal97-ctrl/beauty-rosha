// lib/models/order.dart
//
// Контракт заказа (деньги): FLUTTER.md 2.1 (order_id в КОРНЕ, правило 92),
// 2.4 (total), 2.5 (items). Единая типизированная точка вместо
// Map<String, dynamic> в orders_screen / thank_you_screen / checkout_button.
import 'dart:convert';

/// Заказ (история, детали, оплата).
///
/// Контракт: `POST /api/orders/create` — `order_id` в КОРНЕ (FLUTTER.md 2.1,
/// правило 92). `GET /api/orders/detail` — то же.
class Order {
  /// Создаёт заказ.
  const Order({
    this.id,
    this.status = '',
    this.deliveryMethod = '',
    this.paymentStatus = '',
    this.total = 0,
    this.createdAt,
    this.items = const [],
    this.deliveryData,
    this.firstImage,
  });

  /// Парсит заказ из JSON (`order_id` в корне, fallback `id`).
  factory Order.fromJson(Map<String, dynamic> json) {
    // id: order_id (корень, правило 92) ?? id
    final rawId = json['order_id'] ?? json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');

    // total: num | String
    final totalRaw = json['total'];

    /// Итоговая сумма заказа, RUB.
    final double total;
    if (totalRaw is num) {
      total = totalRaw.toDouble();
    } else if (totalRaw is String) {
      total = double.tryParse(totalRaw) ?? 0;
    } else {
      total = 0;
    }

    // created_at: ISO | null
    final createdAtRaw = json['created_at'];
    final createdAt =
        (createdAtRaw != null && createdAtRaw.toString().isNotEmpty)
        ? DateTime.tryParse(createdAtRaw.toString())
        : null;

    // items: List<Map> | []
    final itemsRaw = json['items'];
    final items = itemsRaw is List
        ? itemsRaw.whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];

    // delivery_data: Map | JSON-строка | null
    Map<String, dynamic>? deliveryData;
    final dd = json['delivery_data'];
    if (dd is Map) {
      deliveryData = Map<String, dynamic>.from(dd);
    } else if (dd is String && dd.isNotEmpty) {
      try {
        final decoded = jsonDecode(dd);
        if (decoded is Map) {
          deliveryData = Map<String, dynamic>.from(decoded);
        }
      } on FormatException catch (_) {}
    }

    return Order(
      id: id,
      status: json['status']?.toString() ?? '',
      deliveryMethod: json['delivery_method']?.toString() ?? '',
      paymentStatus: json['payment_status']?.toString() ?? '',
      total: total,
      createdAt: createdAt,
      items: items,
      deliveryData: deliveryData,
      firstImage: json['_first_image']?.toString(),
    );
  }

  /// ID заказа (корень ответа — §2.1, правило 92).
  final int? id;

  /// Статус заказа (`new`, `processing`, `shipped`, `delivered`, `cancelled`).
  final String status;

  /// Способ доставки (`courier`, `pickup`, `post`, …).
  final String deliveryMethod;

  /// Статус оплаты (`pending`, `paid`, `refunded`, …).
  final String paymentStatus;

  /// Итоговая сумма заказа, RUB.
  final double total;

  /// Дата создания (`created_at`).
  final DateTime? createdAt;

  /// Позиции заказа (`items[]`, JSON).
  final List<Map<String, dynamic>> items;

  /// Данные доставки (`delivery_data`: Map или JSON-строка).
  final Map<String, dynamic>? deliveryData;

  /// Первое изображение (`_first_image`) для превью.
  final String? firstImage;
}
