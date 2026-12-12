// test/core/order_contract_test.dart
//
// Контракт POST /api/orders/create (FLUTTER.md 2.1, правило 92):
// order_id в КОРНЕ ответа. data.order_id — приоритетнее (совместимость).
import 'package:beauty_rosha/core/order_contract.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('extractOrderId', () {
    test('1. order_id в корне', () {
      expect(extractOrderId(<String, dynamic>{'order_id': 123}), 123);
    });

    test('2. data.order_id (вложенный) — приоритет', () {
      expect(
        extractOrderId(<String, dynamic>{
          'data': <String, dynamic>{'order_id': 456},
        }),
        456,
      );
    });

    test('3. order_id строкой -> int', () {
      expect(
        extractOrderId(<String, dynamic>{
          'data': <String, dynamic>{'order_id': '789'},
        }),
        789,
      );
    });

    test('4. нет order_id -> null', () {
      expect(extractOrderId(<String, dynamic>{}), isNull);
      expect(extractOrderId(null), isNull);
    });

    test('5. и корень, и data -> data приоритетнее', () {
      expect(
        extractOrderId(<String, dynamic>{
          'order_id': 123,
          'data': <String, dynamic>{'order_id': 456},
        }),
        456,
      );
    });
  });

  group('extractTotal', () {
    test('1. total в корне', () {
      expect(extractTotal(<String, dynamic>{'total': 1000}), 1000.0);
    });

    test('2. data.total (вложенный) — приоритет', () {
      expect(
        extractTotal(<String, dynamic>{
          'data': <String, dynamic>{'total': 1500},
        }),
        1500.0,
      );
    });

    test('3. нет total -> null', () {
      expect(extractTotal(<String, dynamic>{}), isNull);
      expect(extractTotal(null), isNull);
    });
  });
}
