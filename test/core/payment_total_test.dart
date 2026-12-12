// test/core/payment_total_test.dart
//
// Деньги: кредитные продукты (yandex_split, podeli) НЕ принимают бонусы.
// Обычная оплата — бонусы вычитаются, но не ниже 0.
import 'package:beauty_rosha/core/payment_total.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('1. обычная оплата: бонусы вычитаются', () {
    final t = PaymentTotal.forMethod(
      paymentMethod: 'card',
      cartFinalTotal: 1000,
      deliveryCost: 200,
      bonusAmount: 500,
      currencyRate: 1,
    );
    expect(t, 700.0); // 1000+200-500
  });

  test('2. yandex_split: бонусы НЕ вычитаются', () {
    final t = PaymentTotal.forMethod(
      paymentMethod: 'yandex_split',
      cartFinalTotal: 1000,
      deliveryCost: 200,
      bonusAmount: 500,
      currencyRate: 1,
    );
    expect(t, 1200.0); // 1000+200, без бонусов
  });

  test('3. podeli: бонусы НЕ вычитаются', () {
    final t = PaymentTotal.forMethod(
      paymentMethod: 'podeli',
      cartFinalTotal: 1000,
      deliveryCost: 200,
      bonusAmount: 500,
      currencyRate: 1,
    );
    expect(t, 1200.0);
  });

  test('4. currencyRate: бонусы в валюте', () {
    final t = PaymentTotal.forMethod(
      paymentMethod: 'card',
      cartFinalTotal: 1000,
      deliveryCost: 0,
      bonusAmount: 100,
      currencyRate: 1.5,
    );
    expect(t, 850.0); // 1000 - 100*1.5
  });

  test('5. clamp: бонусы больше суммы -> 0', () {
    final t = PaymentTotal.forMethod(
      paymentMethod: 'card',
      cartFinalTotal: 100,
      deliveryCost: 0,
      bonusAmount: 1000,
      currencyRate: 1,
    );
    expect(t, 0.0);
  });

  test('6. yandex_split + clamp: base < 0 -> 0', () {
    final t = PaymentTotal.forMethod(
      paymentMethod: 'yandex_split',
      cartFinalTotal: 0,
      deliveryCost: 0,
      bonusAmount: 999,
      currencyRate: 1,
    );
    expect(t, 0.0);
  });

  test('7. нет бонусов -> base', () {
    final t = PaymentTotal.forMethod(
      paymentMethod: 'card',
      cartFinalTotal: 500,
      deliveryCost: 100,
      bonusAmount: 0,
      currencyRate: 1,
    );
    expect(t, 600.0);
  });

  test('8. неизвестный метод -> как обычная (с бонусами)', () {
    final t = PaymentTotal.forMethod(
      paymentMethod: 'unknown',
      cartFinalTotal: 1000,
      deliveryCost: 0,
      bonusAmount: 200,
      currencyRate: 1,
    );
    expect(t, 800.0);
  });
}
