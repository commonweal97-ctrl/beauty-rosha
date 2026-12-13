/// Информация об отмене заказа (из /api/orders/cancel-preview)
class CancellationInfo {
  /// Создаёт информацию об отмене.
  const CancellationInfo({
    required this.canCancel,
    required this.fee,
    required this.refund,
    required this.total,
    required this.currency,
    required this.isFree,
    required this.isPaid,
    this.reason,
    this.paymentStatus,
    this.paymentMethod,
    this.deliveryMethod,
    this.deliveryProvider,
  });

  /// Парсит из JSON (§2.4: `total` в корне, `fee`/`refund`).
  factory CancellationInfo.fromJson(Map<String, dynamic> json) {
    return CancellationInfo(
      canCancel: json['can_cancel'] == true,
      reason: json['reason'] as String?,
      fee: (json['fee'] as num?)?.toDouble() ?? 0,
      refund: (json['refund'] as num?)?.toDouble() ?? 0,
      total: (json['total'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] as String?) ?? 'RUB',
      isFree: json['is_free'] == true,
      isPaid: json['is_paid'] == true,
      paymentStatus: json['payment_status'] as String?,
      paymentMethod: json['payment_method'] as String?,
      deliveryMethod: json['delivery_method'] as String?,
      deliveryProvider: json['delivery_provider'] as String?,
    );
  }

  /// Можно ли отменить.
  final bool canCancel;

  /// Причина (если нельзя).
  final String? reason;

  /// Удержание, RUB.
  final double fee;

  /// Возврат, RUB.
  final double refund;

  /// Сумма заказа (§2.4, в корне).
  final double total;

  /// Валюта.
  final String currency;

  /// Бесплатная отмена.
  final bool isFree;

  /// Заказ оплачен.
  final bool isPaid;

  /// Статус оплаты.
  final String? paymentStatus;

  /// Способ оплаты.
  final String? paymentMethod;

  /// Способ доставки.
  final String? deliveryMethod;

  /// Провайдер доставки.
  final String? deliveryProvider;

  /// Форматирует сумму (`1 234 ₽`).
  String formatMoney(double amount) {
    final symbol = currency == 'RUB'
        ? '₽'
        : (currency == 'BYN' ? 'BYN' : (currency == 'KZT' ? '₸' : currency));
    return '${amount.round()} $symbol';
  }
}
