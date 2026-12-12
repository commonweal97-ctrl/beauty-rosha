// test/models/cancellation_info_test.dart
//
// Контракт GET /api/orders/cancel-preview (FLUTTER.md 2.4):
// total в КОРНЕ, fee, refund, currency, is_free, is_paid.
import 'package:beauty_rosha/models/cancellation_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('1. полный JSON (total в корне)', () {
    final c = CancellationInfo.fromJson(<String, dynamic>{
      'can_cancel': true,
      'reason': 'Отмена клиентом',
      'fee': 200,
      'refund': 800,
      'total': 1000,
      'currency': 'RUB',
      'is_free': false,
      'is_paid': true,
      'payment_status': 'paid',
      'payment_method': 'card',
      'delivery_method': 'courier',
      'delivery_provider': 'cdek',
    });
    expect(c.canCancel, isTrue);
    expect(c.reason, 'Отмена клиентом');
    expect(c.fee, 200.0);
    expect(c.refund, 800.0);
    expect(c.total, 1000.0);
    expect(c.currency, 'RUB');
    expect(c.isFree, isFalse);
    expect(c.isPaid, isTrue);
    expect(c.paymentStatus, 'paid');
    expect(c.paymentMethod, 'card');
    expect(c.deliveryMethod, 'courier');
    expect(c.deliveryProvider, 'cdek');
  });

  test('2. total в корне (не в data) — правило 92', () {
    final c = CancellationInfo.fromJson(<String, dynamic>{'total': 500});
    expect(c.total, 500.0);
  });

  test('3. default currency = RUB', () {
    final c = CancellationInfo.fromJson(<String, dynamic>{'can_cancel': false});
    expect(c.currency, 'RUB');
  });

  test('4. пустой JSON -> 0/false/RUB', () {
    final c = CancellationInfo.fromJson(<String, dynamic>{});
    expect(c.canCancel, isFalse);
    expect(c.fee, 0.0);
    expect(c.refund, 0.0);
    expect(c.total, 0.0);
    expect(c.currency, 'RUB');
    expect(c.isFree, isFalse);
    expect(c.isPaid, isFalse);
  });

  test('5. formatMoney RUB -> круглые + ₽', () {
    final c = CancellationInfo.fromJson(<String, dynamic>{'currency': 'RUB'});
    expect(c.formatMoney(1000), '1000 ₽');
  });

  test('6. formatMoney BYN -> BYN', () {
    final c = CancellationInfo.fromJson(<String, dynamic>{'currency': 'BYN'});
    expect(c.formatMoney(1000), '1000 BYN');
  });

  test('7. formatMoney KZT -> ₸', () {
    final c = CancellationInfo.fromJson(<String, dynamic>{'currency': 'KZT'});
    expect(c.formatMoney(5000), '5000 ₸');
  });

  test('8. formatMoney неизвестная валюта -> как есть', () {
    final c = CancellationInfo.fromJson(<String, dynamic>{'currency': 'EUR'});
    expect(c.formatMoney(42), '42 EUR');
  });
}
