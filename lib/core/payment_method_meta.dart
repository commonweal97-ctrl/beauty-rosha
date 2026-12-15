// lib/core/payment_method_meta.dart
//
// Единый источник метаданных способов оплаты (id → label/description/icon).
// Потребители: payment_methods_block, order_payment_sheet, order_detail.

/// Метаданные способа оплаты.
class PaymentMethodMeta {
  /// Создаёт [PaymentMethodMeta].
  const PaymentMethodMeta({
    required this.label,
    required this.description,
    required this.icon,
    this.shortLabel,
  });

  /// Полное название (деталь заказа, выбор оплаты): «Картой онлайн».
  final String label;

  /// Короткое название (компактные места, чекаут): «Картой».
  final String? shortLabel;

  /// Описание: «Банковской картой онлайн».
  final String description;

  /// Путь к иконке.
  final String icon;

  static const Map<String, PaymentMethodMeta> _byId = {
    'card': PaymentMethodMeta(
      label: 'Картой онлайн',
      shortLabel: 'Картой',
      description: 'Банковской картой онлайн',
      icon: 'assets/payment/card-credit-finance.svg',
    ),
    'cod': PaymentMethodMeta(
      label: 'При получении',
      description: 'Оплата при получении заказа',
      icon: 'assets/payment/hand-money-cash-hold-coins.svg',
    ),
    'podeli': PaymentMethodMeta(
      label: 'Подели',
      description: 'Оплата частями без переплат',
      icon: 'assets/payment/logo_podeli.png',
    ),
    'yandex_split': PaymentMethodMeta(
      label: 'Сплит',
      description: 'Оплата частями от Яндекса',
      icon: 'assets/payment/ya_split.png',
    ),
    'invoice': PaymentMethodMeta(
      label: 'По счёту',
      shortLabel: 'Оплата в валюте',
      description: 'Перевод через сервис «Оплати»',
      icon: 'assets/payment/t-bank.png',
    ),
    'offline': PaymentMethodMeta(
      label: 'При получении',
      description: 'Оплата при получении заказа',
      icon: 'assets/payment/hand-money-cash-hold-coins.svg',
    ),
  };

  /// Метаданные по id или `null`, если id неизвестен.
  static PaymentMethodMeta? of(String id) => _byId[id];

  /// Название для отображения: `label`, иначе сам id, иначе «Не указан».
  static String labelOf(String id) {
    final meta = _byId[id];
    if (meta != null) return meta.label;
    return id.isNotEmpty ? id : 'Не указан';
  }
}
