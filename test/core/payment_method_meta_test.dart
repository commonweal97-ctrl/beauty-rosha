import 'package:beauty_rosha/core/payment_method_meta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('labelOf: card → Картой онлайн', () {
    expect(PaymentMethodMeta.labelOf('card'), 'Картой онлайн');
  });
  test('labelOf: cod/offline → При получении', () {
    expect(PaymentMethodMeta.labelOf('cod'), 'При получении');
    expect(PaymentMethodMeta.labelOf('offline'), 'При получении');
  });
  test('labelOf: podeli/yandex_split/invoice', () {
    expect(PaymentMethodMeta.labelOf('podeli'), 'Подели');
    expect(PaymentMethodMeta.labelOf('yandex_split'), 'Сплит');
    expect(PaymentMethodMeta.labelOf('invoice'), 'По счёту');
  });
  test('labelOf: неизвестный id → сам id', () {
    expect(PaymentMethodMeta.labelOf('unknown'), 'unknown');
  });
  test('labelOf: пустой id → Не указан', () {
    expect(PaymentMethodMeta.labelOf(''), 'Не указан');
  });
  test('of: card → shortLabel Картой, description', () {
    final m = PaymentMethodMeta.of('card')!;
    expect(m.shortLabel, 'Картой');
    expect(m.description, 'Банковской картой онлайн');
    expect(m.icon, contains('card-credit-finance'));
  });
  test('of: invoice → shortLabel Оплата в валюте', () {
    expect(PaymentMethodMeta.of('invoice')!.shortLabel, 'Оплата в валюте');
  });
  test('of: неизвестный → null', () {
    expect(PaymentMethodMeta.of('unknown'), isNull);
  });
}
