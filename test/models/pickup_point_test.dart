// test/models/pickup_point_test.dart
//
// Контракт GET /api/pickup/points (FLUTTER.md 2.3):
// delivery_cost_rub приоритетнее delivery_cost, original_cost_rub fallback,
// free_threshold_rub, id/point_id fallback.
import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('1. полный JSON (§2.3)', () {
    final p = PickupPoint.fromJson(<String, dynamic>{
      'id': 42,
      'point_id': 'PVZ-42',
      'name': 'ПВЗ на Ленина',
      'address': 'ул. Ленина, 1',
      'provider': 'cdek',
      'lat': 53.23,
      'lng': 34.32,
      'delivery_cost_rub': 250,
      'delivery_days': '2-3',
      'is_free': false,
      'schedule': 'Пн-Пт 9:00-20:00',
      'phone': '+7 900 000-00-00',
      'free_threshold_rub': 5000,
    });
    expect(p.id, '42');
    expect(p.pointId, 'PVZ-42');
    expect(p.name, 'ПВЗ на Ленина');
    expect(p.address, 'ул. Ленина, 1');
    expect(p.provider, 'cdek');
    expect(p.lat, 53.23);
    expect(p.lng, 34.32);
    expect(p.deliveryCost, 250.0);
    expect(p.deliveryDays, '2-3');
    expect(p.isFree, isFalse);
    expect(p.schedule, 'Пн-Пт 9:00-20:00');
    expect(p.phone, '+7 900 000-00-00');
    expect(p.freeThreshold, 5000.0);
  });

  test('2. delivery_cost_rub приоритетнее delivery_cost', () {
    final p = PickupPoint.fromJson(<String, dynamic>{
      'id': 1,
      'delivery_cost_rub': 100,
      'delivery_cost': 999,
    });
    expect(p.deliveryCost, 100.0);
  });

  test('3. fallback delivery_cost, если нет delivery_cost_rub', () {
    final p = PickupPoint.fromJson(<String, dynamic>{
      'id': 1,
      'delivery_cost': 300,
    });
    expect(p.deliveryCost, 300.0);
  });

  test('4. original_cost_rub -> original_cost -> delivery_cost_rub', () {
    final p1 = PickupPoint.fromJson(<String, dynamic>{
      'id': 1,
      'original_cost_rub': 500,
      'original_cost': 999,
    });
    expect(p1.originalCost, 500.0);
    final p2 = PickupPoint.fromJson(<String, dynamic>{
      'id': 1,
      'original_cost': 700,
    });
    expect(p2.originalCost, 700.0);
    final p3 = PickupPoint.fromJson(<String, dynamic>{
      'id': 1,
      'delivery_cost_rub': 250,
    });
    expect(p3.originalCost, 250.0);
  });

  test('5. id/point_id fallback (нет id -> point_id)', () {
    final p = PickupPoint.fromJson(<String, dynamic>{'point_id': 'PVZ-X'});
    expect(p.id, 'PVZ-X');
    expect(p.pointId, 'PVZ-X');
  });

  test('6. id/point_id fallback (нет point_id -> id)', () {
    final p = PickupPoint.fromJson(<String, dynamic>{'id': 'PVZ-Y'});
    expect(p.id, 'PVZ-Y');
    expect(p.pointId, 'PVZ-Y');
  });

  test('7. free_threshold_rub приоритетнее free_threshold', () {
    final p = PickupPoint.fromJson(<String, dynamic>{
      'id': 1,
      'free_threshold_rub': 3000,
      'free_threshold': 9999,
    });
    expect(p.freeThreshold, 3000.0);
  });

  test('8. default freeThreshold = 5000', () {
    final p = PickupPoint.fromJson(<String, dynamic>{'id': 1});
    expect(p.freeThreshold, 5000.0);
  });

  test('9. lat/lng строкой -> double', () {
    final p = PickupPoint.fromJson(<String, dynamic>{
      'id': 1,
      'lat': '53.5',
      'lng': '34.5',
    });
    expect(p.lat, 53.5);
    expect(p.lng, 34.5);
  });

  test('10. пустой JSON -> defaults', () {
    final p = PickupPoint.fromJson(<String, dynamic>{});
    expect(p.id, '');
    expect(p.pointId, '');
    expect(p.name, '');
    expect(p.address, '');
    expect(p.provider, '');
    expect(p.lat, 0.0);
    expect(p.lng, 0.0);
    expect(p.deliveryCost, 0.0);
    expect(p.deliveryDays, '');
    expect(p.isFree, isFalse);
    expect(p.schedule, '');
    expect(p.phone, '');
    expect(p.freeThreshold, 5000.0);
  });
}
