import 'package:flutter_test/flutter_test.dart';

import 'package:beauty_rosha/core/pickup_parse.dart';
import 'package:beauty_rosha/core/pickup_urls.dart';

Map<String, dynamic> _pt(int id) => {
  'id': '$id',
  'point_id': '$id',
  'name': 'ПВЗ $id',
  'address': 'Адрес $id',
  'provider': 'yandex',
  'lat': 53.23,
  'lng': 34.32,
  'delivery_days': '1-3',
};

void main() {
  group('parsePickupPoints', () {
    test('null/empty -> пусто', () {
      expect(parsePickupPoints(null), isEmpty);
      expect(parsePickupPoints(<dynamic>[]), isEmpty);
    });

    test('валидные + мусор -> только Map', () {
      final r = parsePickupPoints(<dynamic>[_pt(1), 'bad', 42, _pt(2)]);
      expect(r.length, 2);
      expect(r.first.name, 'ПВЗ 1');
    });
  });

  group('parsePickupClusters', () {
    test('null/empty -> пусто', () {
      expect(parsePickupClusters(null), isEmpty);
      expect(parsePickupClusters(<dynamic>[]), isEmpty);
    });

    test('валидный кластер', () {
      final r = parsePickupClusters(<dynamic>[
        <String, dynamic>{
          'lat': 53.2,
          'lng': 34.3,
          'count': 5,
          'provider': 'yandex',
        },
      ]);
      expect(r.length, 1);
    });
  });

  group('pickupPointsUrl', () {
    test('city+limit+offset+cart_total', () {
      final u = pickupPointsUrl(
        city: 'Брянск',
        limit: 20,
        offset: 40,
        cartTotal: 3200,
      );
      expect(u, contains('city=Брянск'));
      expect(u, contains('limit=20'));
      expect(u, contains('offset=40'));
      expect(u, contains('cart_total=3200'));
      expect(u, isNot(contains('search=')));
    });

    test('search кодируется', () {
      final u = pickupPointsUrl(city: 'Москва', search: 'ПВЗ 1');
      expect(u, contains('search=${Uri.encodeComponent('ПВЗ 1')}'));
    });

    test('bbox + limit 500', () {
      final u = pickupPointsUrl(
        city: 'СПб',
        bbox: '50,30,60,40',
        limit: 500,
        cartTotal: 0,
      );
      expect(u, contains('bbox=50,30,60,40'));
      expect(u, contains('limit=500'));
    });

    test('пустой search не добавляется', () {
      final u = pickupPointsUrl(city: 'Тула', search: '   ');
      expect(u, isNot(contains('search=')));
    });
  });

  group('pickupClustersUrl', () {
    test('city+bbox+zoom+cart_total', () {
      final u = pickupClustersUrl(
        city: 'Москва',
        bbox: '55.5,37.3,56.0,37.9',
        zoom: 12,
        cartTotal: 3200,
      );
      expect(u, contains('bbox=55.5,37.3,56.0,37.9'));
      expect(u, contains('zoom=12'));
      expect(u, contains('city=Москва'));
      expect(u, contains('cart_total=3200'));
    });

    test('без cart_total', () {
      final u = pickupClustersUrl(city: 'Тула', bbox: '1,2,3,4', zoom: 11);
      expect(u, isNot(contains('cart_total=')));
    });
  });
}
