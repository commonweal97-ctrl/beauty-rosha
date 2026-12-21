import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('setFromInitiate delivery hydrate (SSOT)', () {
    test('pickup-point: point -> selectedPickupPoint', () {
      final p = CheckoutProvider();
      p.setFromInitiate(<String, dynamic>{
        'delivery': <String, dynamic>{
          'method': 'pickup-point',
          'provider': 'ozon',
          'point': <String, dynamic>{
            'point_id': 'oz-1',
            'provider': 'ozon',
            'name': 'ПВЗ Ozon',
            'address': 'ул. Ленина, 1',
            'city': 'Москва',
            'schedule': '10:00-20:00',
            'phone': '+79990000000',
            'lat': 55.75,
            'lng': 37.61,
          },
          'address': 'ул. Ленина, 1',
          'city': 'Москва',
        },
      });
      expect(p.deliveryMethod, 'pickup-point');
      final pt = p.selectedPickupPoint;
      expect(pt, isNotNull);
      expect(pt!.pointId, 'oz-1');
      expect(pt.name, 'ПВЗ Ozon');
      expect(pt.address, 'ул. Ленина, 1');
    });

    test('courier: address + delivery_data -> courierAddress/courierData', () {
      final p = CheckoutProvider();
      p.setFromInitiate(<String, dynamic>{
        'delivery': <String, dynamic>{
          'method': 'courier',
          'address': 'ул. Мира, 5, кв. 10',
          'delivery_data': <String, dynamic>{
            'address': 'ул. Мира, 5, кв. 10',
            'comment': 'домофон 10',
          },
        },
      });
      expect(p.deliveryMethod, 'courier');
      expect(p.courierAddress, 'ул. Мира, 5, кв. 10');
      expect(p.courierData['comment'], 'домофон 10');
    });

    test('pickup-store: delivery_data.store_id -> selectedStore', () {
      final p = CheckoutProvider();
      p.setFromInitiate(<String, dynamic>{
        'delivery': <String, dynamic>{
          'method': 'pickup-store',
          'address': 'ТЦ Ривьера, 1 этаж',
          'delivery_data': <String, dynamic>{
            'store_id': 42,
            'name': 'Магазин №42',
            'address': 'ТЦ Ривьера, 1 этаж',
          },
        },
      });
      expect(p.deliveryMethod, 'pickup-store');
      final s = p.selectedStore;
      expect(s, isNotNull);
      expect(s!.id, 42);
      expect(s.name, 'Магазин №42');
      expect(s.address, 'ТЦ Ривьера, 1 этаж');
    });

    test('старый бэкенд: без method/point -> локальные поля не затёрты', () {
      final p = CheckoutProvider();
      p.setFromInitiate(<String, dynamic>{
        'delivery': <String, dynamic>{'cost': 300},
      });
      // дефолт провайдера — pickup-store (не затёрт сервером)
      expect(p.deliveryMethod, 'pickup-store');
      expect(p.selectedPickupPoint, isNull);
      expect(p.selectedStore, isNull);
      expect(p.courierAddress, isEmpty);
    });
  });
}
