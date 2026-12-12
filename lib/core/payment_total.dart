// lib/core/payment_total.dart
//
// Расчёт итоговой суммы для оплаты (деньги).
// Правило: кредитные продукты (yandex_split, podeli) НЕ принимают бонусы —
// сумма = cart.finalTotal + deliveryCost (без вычета бонусов).
// Обычная оплата — с вычетом бонусов (не ниже 0).
//
// Единая точка вместо inline в payment_methods_block.dart:145-146.
class PaymentTotal {
  /// Итог для оплаты с учётом метода.
  static double forMethod({
    required String paymentMethod,
    required double cartFinalTotal,
    required double deliveryCost,
    required double bonusAmount,
    required double currencyRate,
  }) {
    final base = cartFinalTotal + deliveryCost;
    final isCredit =
        paymentMethod == 'yandex_split' || paymentMethod == 'podeli';
    if (isCredit) {
      return base < 0 ? 0.0 : base;
    }
    final withBonus = base - bonusAmount * currencyRate;
    return withBonus < 0 ? 0.0 : withBonus;
  }
}
