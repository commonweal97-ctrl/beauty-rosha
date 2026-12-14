import 'package:beauty_rosha/screens/checkout/models/courier_address.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';

Placemark _pm({
  String? locality,
  String? administrativeArea,
  String? street,
  String? subThoroughfare,
}) => Placemark(
  locality: locality,
  administrativeArea: administrativeArea,
  street: street,
  subThoroughfare: subThoroughfare,
);

void main() {
  group('CourierAddress.fromPlacemark', () {
    test('Брянск + улица + дом -> «г Брянск, ул. Ленина, 1»', () {
      final r = CourierAddress.fromPlacemark(
        _pm(locality: 'Брянск', street: 'ул. Ленина', subThoroughfare: '1'),
      );
      expect(r, 'г Брянск, ул. Ленина, 1');
    });

    test('другой город -> как есть (регион НЕ проверяется)', () {
      final r = CourierAddress.fromPlacemark(
        _pm(locality: 'Москва', street: 'Тверская', subThoroughfare: '5'),
      );
      expect(r, 'Москва, Тверская, 5');
    });

    test('пустой city (locality и adminArea пусты) -> ""', () {
      final r = CourierAddress.fromPlacemark(_pm(street: 'ул. Ленина'));
      expect(r, '');
    });

    test('city = administrativeArea (locality null)', () {
      final r = CourierAddress.fromPlacemark(
        _pm(administrativeArea: 'Брянск', street: 'Мира', subThoroughfare: '2'),
      );
      expect(r, 'г Брянск, Мира, 2');
    });

    test('house уже в street -> не дублируется', () {
      final r = CourierAddress.fromPlacemark(
        _pm(locality: 'Брянск', street: 'ул. Ленина 1', subThoroughfare: '1'),
      );
      expect(r, 'г Брянск, ул. Ленина 1');
    });

    test('только street (без house)', () {
      final r = CourierAddress.fromPlacemark(
        _pm(locality: 'Брянск', street: 'ул. Ленина'),
      );
      expect(r, 'г Брянск, ул. Ленина');
    });
  });

  group('CourierAddress.fromSuggestion', () {
    test('value -> строка', () {
      expect(
        CourierAddress.fromSuggestion({'value': 'г Брянск, ул. Мира, 1'}),
        'г Брянск, ул. Мира, 1',
      );
    });

    test('нет value -> ""', () {
      expect(CourierAddress.fromSuggestion({}), '');
    });
  });

  group('CourierAddress.coordsFromSuggestion', () {
    test('lat/lon -> координаты', () {
      final c = CourierAddress.coordsFromSuggestion({
        'lat': '53.24',
        'lon': '34.36',
      });
      expect(c?.lat, 53.24);
      expect(c?.lon, 34.36);
    });

    test('нет координат -> null', () {
      expect(CourierAddress.coordsFromSuggestion({}), isNull);
    });

    test('нечисловые -> null', () {
      expect(
        CourierAddress.coordsFromSuggestion({'lat': 'abc', 'lon': 'def'}),
        isNull,
      );
    });
  });

  group('CourierAddress.isValidText', () {
    test('>= 5 символов -> true', () {
      expect(CourierAddress.isValidText('ул. Ленина'), isTrue);
      expect(CourierAddress.isValidText('12345'), isTrue);
    });

    test('< 5 -> false', () {
      expect(CourierAddress.isValidText('ул.'), isFalse);
      expect(CourierAddress.isValidText(''), isFalse);
    });

    test('пробелы не считаются (trim)', () {
      expect(CourierAddress.isValidText('   ул   '), isFalse);
    });
  });
}
