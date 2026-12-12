// test/models/order_test.dart
//
// Контракт заказа (деньги): FLUTTER.md 2.1 (order_id в КОРНЕ, правило 92),
// 2.4 (total), 2.5 (items). Order.fromJson — единая точка.
import 'package:beauty_rosha/models/order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('1. полный JSON (все поля)', () {
    final o = Order.fromJson(<String, dynamic>{
      'order_id': 123,
      'status': 'processing',
      'delivery_method': 'courier',
      'payment_status': 'paid',
      'total': 1500,
      'created_at': '2026-12-12T10:00:00',
      'items': <dynamic>[
        <String, dynamic>{'product_id': 1, 'quantity': 2},
      ],
      '_first_image': 'img.webp',
    });
    expect(o.id, 123);
    expect(o.status, 'processing');
    expect(o.deliveryMethod, 'courier');
    expect(o.paymentStatus, 'paid');
    expect(o.total, 1500.0);
    expect(o.createdAt, DateTime.parse('2026-12-12T10:00:00'));
    expect(o.items.length, 1);
    expect(o.items.first['product_id'], 1);
    expect(o.firstImage, 'img.webp');
  });

  test('2. order_id в корне (правило 92), не в data', () {
    final o = Order.fromJson(<String, dynamic>{'order_id': 42});
    expect(o.id, 42);
  });

  test('3. fallback на id, если order_id нет', () {
    final o = Order.fromJson(<String, dynamic>{'id': 99});
    expect(o.id, 99);
  });

  test('4. order_id строкой -> int', () {
    final o = Order.fromJson(<String, dynamic>{'order_id': '777'});
    expect(o.id, 777);
  });

  test('5. total строкой -> double', () {
    final o = Order.fromJson(<String, dynamic>{'total': '1500.50'});
    expect(o.total, 1500.50);
  });

  test('6. total null -> 0.0', () {
    final o = Order.fromJson(<String, dynamic>{});
    expect(o.total, 0.0);
  });

  test('7. created_at битый -> null (не падает)', () {
    final o = Order.fromJson(<String, dynamic>{'created_at': 'not-a-date'});
    expect(o.createdAt, isNull);
  });

  test('8. items не List -> []', () {
    final o = Order.fromJson(<String, dynamic>{'items': 'oops'});
    expect(o.items, isEmpty);
  });

  test('9. delivery_data JSON-строкой -> Map', () {
    final o = Order.fromJson(<String, dynamic>{
      'delivery_data': '{"address":"Moscow"}',
    });
    expect(o.deliveryData, isNotNull);
    expect(o.deliveryData?['address'], 'Moscow');
  });

  test('10. delivery_data битый JSON -> null', () {
    final o = Order.fromJson(<String, dynamic>{'delivery_data': '{not-json'});
    expect(o.deliveryData, isNull);
  });
}
