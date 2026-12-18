// lib/models/order_detail_view.dart
//
// Pure-вычисления экрана деталей заказа (деньги/статусы/доставка).
// Вынесено из order_detail_screen (бог-метод build) — тестируется без виджета.

import 'dart:convert';

import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/json_utils.dart' as ju;

/// Вычисленные поля заказа для отображения (без виджета/state).
class OrderDetailView {
  /// Создаёт view.
  const OrderDetailView({
    required this.saleDiscount,
    required this.loyaltyDiscount,
    required this.promoDiscount,
    required this.firstOrderDiscount,
    required this.bonusDiscount,
    required this.deliveryCost,
    required this.total,
    required this.subtotal,
    required this.deliveryMethod,
    required this.paymentMethod,
    required this.isPaid,
    required this.orderStatus,
    required this.statusText,
    required this.statusColor,
    required this.statusClass,
    required this.canPay,
    required this.canCancel,
    required this.deliveryData,
    required this.provider,
    required this.isExportedToDelivery,
    required this.showTracking,
    required this.showDeliveryProgress,
  });

  /// Строит view из сырого заказа (`GET /api/orders/{id}`).
  factory OrderDetailView.fromOrder(Map<String, dynamic> order) {
    final saleDiscount = ju.asDouble(order['sale_discount'] ?? 0) ?? 0;
    final loyaltyDiscount = ju.asDouble(order['loyalty_discount']) ?? 0;
    final promoDiscount = ju.asDouble(order['promo_discount']) ?? 0;
    final firstOrderDiscount =
        ju.asDouble(order['first_order_discount'] ?? 0) ?? 0;
    final bonusDiscount = ju.asDouble(order['bonus_discount']) ?? 0;
    final deliveryCost = ju.asDouble(order['delivery_cost']) ?? 0;
    final total = ju.asDouble(order['total']) ?? 0;
    // Сервер — единственный источник (orders.subtotal в GET /api/orders/detail).
    // Fallback убран: сервер всегда шлёт subtotal.
    final subtotal = ju.asDouble(order['subtotal']) ?? 0;

    final deliveryMethod = asString(order['delivery_method']) ?? '';
    final paymentMethod = asString(order['payment_method']) ?? '';
    final isPaid = asString(order['payment_status']) == 'paid';
    final orderStatus = asString(order['status']) ?? '';
    // SSOT (правило 120): статус-текст и цвет — с сервера (status_text/status_color).
    // Fallback null — только для старых данных (без этих полей).
    final statusText = asString(order['status_text']);
    final statusColor = asString(order['status_color']);
    // SSOT (правило 120): класс статуса (paid/awaiting/cancelled/processing) — с сервера.
    final statusClass = asString(order['status_class']);

    const terminalStatuses = {
      'completed',
      'payment_failed',
      'cancelled',
      'returned',
      'partial_returned',
    };
    // SSOT (правило 120): флаги с сервера;
    // fallback — старая логика для старых данных
    final canPay =
        (order['can_pay'] as bool?) ??
        (!isPaid && !terminalStatuses.contains(orderStatus));
    final canCancel =
        (order['can_cancel'] as bool?) ??
        !terminalStatuses.contains(orderStatus);
    final showDeliveryProgress =
        (order['show_delivery_progress'] as bool?) ??
        ![
          'payment_failed',
          'cancelled',
          'returned',
          'partial_returned',
        ].contains(orderStatus);

    final deliveryData = parseDeliveryData(order['delivery_data']);
    final provider = (deliveryData['provider'] ?? '').toString();

    final isExportedToDelivery =
        order['cdek_export_status'] == 'success' ||
        order['yandex_export_status'] == 'success' ||
        order['fivepost_export_status'] == 'success' ||
        order['russianpost_export_status'] == 'success' ||
        order['ozon_export_status'] == 'success';

    final showTracking =
        (order['show_tracking'] as bool?) ??
        (!terminalStatuses.contains(orderStatus) &&
            !['pending', 'awaiting_payment'].contains(orderStatus) &&
            deliveryMethod != 'courier' &&
            isExportedToDelivery);

    return OrderDetailView(
      saleDiscount: saleDiscount,
      loyaltyDiscount: loyaltyDiscount,
      promoDiscount: promoDiscount,
      firstOrderDiscount: firstOrderDiscount,
      bonusDiscount: bonusDiscount,
      deliveryCost: deliveryCost,
      total: total,
      subtotal: subtotal,
      deliveryMethod: deliveryMethod,
      paymentMethod: paymentMethod,
      isPaid: isPaid,
      orderStatus: orderStatus,
      statusText: statusText,
      statusColor: statusColor,
      statusClass: statusClass,
      canPay: canPay,
      canCancel: canCancel,
      showDeliveryProgress: showDeliveryProgress,
      deliveryData: deliveryData,
      provider: provider,
      isExportedToDelivery: isExportedToDelivery,
      showTracking: showTracking,
    );
  }

  /// Парсит `delivery_data` (строка JSON или Map). Всегда возвращает Map.
  static Map<String, dynamic> parseDeliveryData(Object? raw) {
    Object? parsed;
    if (raw != null) {
      if (raw is String) {
        try {
          parsed = jsonDecode(raw);
        } on FormatException catch (_) {
          parsed = null;
        }
      } else {
        parsed = raw;
      }
    }
    if (parsed is Map) return Map<String, dynamic>.from(parsed);
    return <String, dynamic>{};
  }

  /// Скидка по акции (sale).
  final double saleDiscount;

  /// Скидка по лояльности.
  final double loyaltyDiscount;

  /// Скидка по промокоду.
  final double promoDiscount;

  /// Скидка первого заказа.
  final double firstOrderDiscount;

  /// Скидка бонусами.
  final double bonusDiscount;

  /// Стоимость доставки.
  final double deliveryCost;

  /// Итоговая сумма.
  final double total;

  /// Сумма товаров (total + скидки − доставка).
  final double subtotal;

  /// Способ доставки (pickup-store/courier/pickup-point).
  final String deliveryMethod;

  /// Способ оплаты.
  final String paymentMethod;

  /// Оплачен ли заказ.
  final bool isPaid;

  /// Статус заказа.
  final String orderStatus;

  /// Текст статуса с сервера (SSOT, правило 120; null — старые данные).
  final String? statusText;

  /// Цвет статуса с сервера (hex, SSOT; null — старые данные).
  final String? statusColor;

  /// Класс статуса с сервера (paid/awaiting/cancelled/processing; null — старые данные).
  final String? statusClass;

  /// Можно ли оплатить.
  final bool canPay;

  /// Можно ли отменить.
  final bool canCancel;

  /// delivery_data (Map).
  final Map<String, dynamic> deliveryData;

  /// Провайдер доставки (cdek/yandex/...).
  final String provider;

  /// Экспортирован ли заказ в службу доставки.
  final bool isExportedToDelivery;

  /// Показывать ли трекинг.
  final bool showTracking;

  /// Показывать ли блок «Статус доставки» (SSOT с сервера).
  final bool showDeliveryProgress;
}
