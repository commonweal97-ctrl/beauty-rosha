// test/models/tracking_data_test.dart
import 'package:beauty_rosha/models/tracking_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TrackingData.fromJson', () {
    test('полный ответ cdek', () {
      final d = TrackingData.fromJson(<String, dynamic>{
        'provider': 'cdek',
        'history': [
          {
            'date': '2026-12-01',
            'time': '10:00',
            'title': 'Принят',
            'city': 'Москва',
          },
          {
            'date': '2026-12-02',
            'time': '12:30',
            'title': 'В пути',
            'city': 'Тверь',
          },
        ],
        'tracking_url': 'https://www.cdek.ru/ru/tracking/?order_id=123',
        'estimated_delivery_date': '2026-12-05',
        'cdek_number': '123',
      });
      expect(d.provider, 'cdek');
      expect(d.history.length, 2);
      expect(d.history[0].title, 'Принят');
      expect(d.history[1].city, 'Тверь');
      expect(d.trackingUrl, contains('cdek.ru'));
      expect(d.estimatedDeliveryDate, '2026-12-05');
      expect(d.cdekNumber, '123');
      expect(d.trackingNumber, isNull);
    });

    test('russian_post: tracking_number', () {
      final d = TrackingData.fromJson(<String, dynamic>{
        'provider': 'russian_post',
        'tracking_number': 'RR123456789RU',
      });
      expect(d.provider, 'russian_post');
      expect(d.trackingNumber, 'RR123456789RU');
      expect(d.cdekNumber, isNull);
    });

    test('пустой history -> []', () {
      final d = TrackingData.fromJson(<String, dynamic>{
        'provider': 'ozon',
        'history': <dynamic>[],
      });
      expect(d.history, isEmpty);
    });

    test('нет history -> []', () {
      final d = TrackingData.fromJson(<String, dynamic>{'provider': 'ozon'});
      expect(d.history, isEmpty);
    });

    test('history не список -> []', () {
      final d = TrackingData.fromJson(<String, dynamic>{
        'provider': 'ozon',
        'history': 'bad',
      });
      expect(d.history, isEmpty);
    });

    test('битые типы: cdek_number=123 -> строка', () {
      final d = TrackingData.fromJson(<String, dynamic>{
        'provider': 'cdek',
        'cdek_number': 123,
      });
      expect(d.cdekNumber, '123');
    });

    test('пустой json -> дефолты', () {
      final d = TrackingData.fromJson(<String, dynamic>{});
      expect(d.provider, '');
      expect(d.history, isEmpty);
      expect(d.trackingUrl, isNull);
      expect(d.estimatedDeliveryDate, isNull);
      expect(d.cdekNumber, isNull);
      expect(d.trackingNumber, isNull);
    });

    test('toJson round-trip', () {
      final src = TrackingData.fromJson(<String, dynamic>{
        'provider': 'cdek',
        'history': [
          {'date': 'd', 'time': 't', 'title': 'x', 'city': 'c'},
        ],
        'tracking_url': 'https://u',
        'estimated_delivery_date': '2026-01-01',
        'cdek_number': '9',
      });
      final back = TrackingData.fromJson(src.toJson());
      expect(back.provider, src.provider);
      expect(back.history.length, 1);
      expect(back.history[0].title, 'x');
      expect(back.trackingUrl, src.trackingUrl);
      expect(back.cdekNumber, '9');
    });
  });

  group('TrackingEvent.fromJson', () {
    test('битые поля -> пустые строки', () {
      final e = TrackingEvent.fromJson(<String, dynamic>{
        'date': 123,
        'title': null,
      });
      expect(e.date, '123');
      expect(e.title, '');
      expect(e.time, '');
      expect(e.city, '');
    });
  });
}
