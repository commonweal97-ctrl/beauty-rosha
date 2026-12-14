// test/screens/checkout/models/courier_address_test.dart
// Парсинг адреса курьера (деньги, правило 120: сервер — источник зоны).
import 'package:beauty_rosha/screens/checkout/models/courier_address.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';

void main() {
  group('CourierAddress.fromPlacemark', () {
    test('1. Брянск + улица + дом → г Брянск, ул. Ленина, 1', () {
      const p = Placemark(
        locality: 'Брянск',
        street: 'ул. Ленина',
        subThoroughfare: '1',
      );
      expect(CourierAddress.fromPlacemark(p), 'г Брянск, ул. Ленина, 1');
    });

    test(
      '2. Москва → НЕ фильтрует (правило 120: сервер отклонит COURIER_ZONE)',
      () {
        const p = Placemark(
          locality: 'Москва',
          street: 'Тверская',
          subThoroughfare: '1',
        );
        // Город НЕ Брянск → префикс = city как есть (не 'г Москва')
        expect(CourierAddress.fromPlacemark(p), 'Москва, Тверская, 1');
      },
    );

    test('3. house в street (дубль) → street без дубля', () {
      const p = Placemark(
        locality: 'Брянск',
        street: 'ул. Ленина 1',
        subThoroughfare: '1',
      );
      expect(CourierAddress.fromPlacemark(p), 'г Брянск, ул. Ленина 1');
    });

    test('4. только street', () {
      const p = Placemark(locality: 'Брянск', street: 'ул. Ленина');
      expect(CourierAddress.fromPlacemark(p), 'г Брянск, ул. Ленина');
    });

    test('5. только house', () {
      const p = Placemark(locality: 'Брянск', subThoroughfare: '1');
      expect(CourierAddress.fromPlacemark(p), 'г Брянск, 1');
    });

    test('6. пустой city → пусто', () {
      const p = Placemark(street: 'ул. Ленина', subThoroughfare: '1');
      expect(CourierAddress.fromPlacemark(p), '');
    });

    test('7. city пусто, administrativeArea есть → использует его', () {
      const p = Placemark(
        administrativeArea: 'Брянская область',
        street: 'ул. Ленина',
        subThoroughfare: '1',
      );
      expect(
        CourierAddress.fromPlacemark(p),
        'Брянская область, ул. Ленина, 1',
      );
    });
  });

  group('CourierAddress.fromSuggestion', () {
    test('8. value → строка', () {
      final m = <String, dynamic>{'value': 'г Брянск, ул. Ленина, 1'};
      expect(CourierAddress.fromSuggestion(m), 'г Брянск, ул. Ленина, 1');
    });

    test('9. null → пусто', () {
      final m = <String, dynamic>{};
      expect(CourierAddress.fromSuggestion(m), '');
    });
  });

  group('CourierAddress.coordsFromSuggestion', () {
    test('10. lat/lon → координаты', () {
      final m = <String, dynamic>{'lat': '53.235855', 'lon': '34.353958'};
      final c = CourierAddress.coordsFromSuggestion(m);
      expect(c, isNotNull);
      expect(c!.lat, 53.235855);
      expect(c.lon, 34.353958);
    });

    test('11. нет lat/lon → null', () {
      final m = <String, dynamic>{'value': 'Брянск'};
      expect(CourierAddress.coordsFromSuggestion(m), isNull);
    });
  });

  group('CourierAddress.isValidText', () {
    test('12. < 5 → false', () {
      expect(CourierAddress.isValidText('Брян'), isFalse);
      expect(CourierAddress.isValidText(''), isFalse);
    });

    test('13. >= 5 → true', () {
      expect(CourierAddress.isValidText('Брянск'), isTrue);
      expect(CourierAddress.isValidText('г Брянск, ул. Ленина 1'), isTrue);
    });

    test('14. trim перед проверкой', () {
      expect(CourierAddress.isValidText('  Брян  '), isFalse);
      expect(CourierAddress.isValidText('  Брянск  '), isTrue);
    });
  });
}
