// lib/models/order.dart
//
// Контракт заказа (деньги): FLUTTER.md 2.1 (order_id в КОРНЕ, правило 92),
// 2.4 (total), 2.5 (items). Единая типизированная точка вместо
// Map<String, dynamic> в orders_screen / thank_you_screen / checkout_button.
import 'dart:convert';

class Order {
  final int? id;
  final String status;
  final String deliveryMethod;
  final String paymentStatus;
  final double total;
  final DateTime? createdAt;
  final List<Map<String, dynamic>> items;
  final Map<String, dynamic>? deliveryData;
  final String? firstImage;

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

  factory Order.fromJson(Map<String, dynamic> json) {
    // id: order_id (корень, правило 92) ?? id
    final rawId = json['order_id'] ?? json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');

    // total: num | String
    final totalRaw = json['total'];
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
    final DateTime? createdAt = (createdAtRaw != null &&
            createdAtRaw.toString().isNotEmpty)
        ? DateTime.tryParse(createdAtRaw.toString())
        : null;

    // items: List<Map> | []
    final itemsRaw = json['items'];
    final List<Map<String, dynamic>> items = itemsRaw is List
        ? itemsRaw.whereType<Map>().map(Map<String, dynamic>.from).toList()
        : const [];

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
      } catch (_) {}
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
}
