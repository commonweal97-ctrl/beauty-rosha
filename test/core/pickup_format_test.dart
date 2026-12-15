import 'package:beauty_rosha/core/pickup_format.dart';
import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatDays (склонение)', () {
    test('1 -> «1 день»', () => expect(formatDays(1), '1 день'));
    test('2 -> «2 дня»', () => expect(formatDays(2), '2 дня'));
    test('5 -> «5 дней»', () => expect(formatDays(5), '5 дней'));
    test(
      '11 -> «11 дней» (исключение)',
      () => expect(formatDays(11), '11 дней'),
    );
    test('21 -> «21 день»', () => expect(formatDays(21), '21 день'));
    test('22 -> «22 дня»', () => expect(formatDays(22), '22 дня'));
    test('0 -> «0 дней»', () => expect(formatDays(0), '0 дней'));
  });

  group('formatDeliveryDays (диапазон)', () {
    test('«1-3» -> «1 день – 3 дня»', () {
      expect(formatDeliveryDays('1-3'), '1 день – 3 дня');
    });
    test('«5» -> «5 дней»', () => expect(formatDeliveryDays('5'), '5 дней'));
    test('«3-3» -> «3 дня» (min == max)', () {
      expect(formatDeliveryDays('3-3'), '3 дня');
    });
    test('«2-5» -> «2 дня – 5 дней»', () {
      expect(formatDeliveryDays('2-5'), '2 дня – 5 дней');
    });
    test('«» -> «0 дней»', () => expect(formatDeliveryDays(''), '0 дней'));
    test('«1-3 дня» (текст) -> «1 день – 3 дня»', () {
      expect(formatDeliveryDays('1-3 дня'), '1 день – 3 дня');
    });
  });

  group('providerDaysLabel', () {
    PickupPoint p(String provider, String days) => PickupPoint(
      id: '1',
      pointId: 'p1',
      provider: provider,
      name: 'ПВЗ',
      address: 'Адрес',
      lat: 53.23,
      lng: 34.32,
      deliveryCost: 0,
      originalCost: 0,
      deliveryDays: days,
      isFree: false,
    );

    test('пусто -> ""', () {
      expect(providerDaysLabel(const [], 'yandex'), '');
    });
    test('нет точек провайдера -> ""', () {
      expect(providerDaysLabel([p('ozon', '1-3')], 'yandex'), '');
    });
    test('одна точка, 1 день -> «1 день»', () {
      expect(providerDaysLabel([p('yandex', '1')], 'yandex'), '1 день');
    });
    test('диапазон 1-3 -> «1-3 дня»', () {
      expect(providerDaysLabel([p('yandex', '1-3')], 'yandex'), '1-3 дня');
    });
    test('несколько точек: min/max', () {
      expect(
        providerDaysLabel([p('yandex', '2-4'), p('yandex', '1-3')], 'yandex'),
        '1-4 дня',
      );
    });
    test('другой провайдер не влияет', () {
      expect(
        providerDaysLabel([p('yandex', '1-2'), p('ozon', '5-7')], 'yandex'),
        '1-2 дня',
      );
    });
    test('пустые deliveryDays -> ""', () {
      expect(providerDaysLabel([p('yandex', '')], 'yandex'), '');
    });
  });
}
