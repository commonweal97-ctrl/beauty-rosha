// test/screens/profile/order_detail_actions_test.dart
import 'package:beauty_rosha/screens/profile/order_detail_actions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildPaymentUrl', () {
    test('card: /api/payment/pay', () {
      final url = OrderDetailActions.buildPaymentUrl(
        orderId: 123,
        total: 5000.7,
        method: 'card',
        token: 'tok',
      );
      expect(url, contains('/api/payment/pay'));
      expect(url, contains('order_id=123'));
      expect(url, contains('amount=5000'));
      expect(url, contains('token=tok'));
    });
    test('podeli: /api/payment/podeli-pay', () {
      final url = OrderDetailActions.buildPaymentUrl(
        orderId: 7,
        total: 1000,
        method: 'podeli',
        token: 't',
      );
      expect(url, contains('/api/payment/podeli-pay'));
      expect(url, contains('order_id=7'));
    });
    test('yandex_split: /api/payment/yandex-pay', () {
      final url = OrderDetailActions.buildPaymentUrl(
        orderId: 9,
        total: 2000,
        method: 'yandex_split',
        token: 't',
      );
      expect(url, contains('/api/payment/yandex-pay'));
      expect(url, contains('amount=2000'));
    });
  });

  group('trackingUrl', () {
    test('cdek: cdek_number -> cdek.ru', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'cdek',
        response: {'cdek_number': '123456'},
        order: {},
      );
      expect(url, contains('cdek.ru'));
      expect(url, contains('123456'));
    });
    test('cdek: без номера -> null', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'cdek',
        response: {},
        order: {},
      );
      expect(url, isNull);
    });
    test('russian_post: tracking_number -> pochta.ru', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'russian_post',
        response: {'tracking_number': 'RR123'},
        order: {},
      );
      expect(url, contains('pochta.ru'));
      expect(url, contains('RR123'));
    });
    test('russian_post: без номера -> custom_tracking_url', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'russian_post',
        response: {},
        order: {'custom_tracking_url': 'https://track.example/x'},
      );
      expect(url, 'https://track.example/x');
    });
    test('ozon: tracking_url', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'ozon',
        response: {'tracking_url': 'https://ozon.ru/track/1'},
        order: {},
      );
      expect(url, 'https://ozon.ru/track/1');
    });
    test('ozon: без tracking_url -> custom_tracking_url', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'ozon',
        response: {},
        order: {'custom_tracking_url': 'https://c/x'},
      );
      expect(url, 'https://c/x');
    });
    test('fivepost: custom_tracking_url приоритет', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'fivepost',
        response: {},
        order: {
          'custom_tracking_url': 'https://custom/1',
          'fivepost_sender_order_id': 42,
        },
      );
      expect(url, 'https://custom/1');
    });
    test('fivepost: без custom -> fivepost.ru/tracking/<id>', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'fivepost',
        response: {},
        order: {'fivepost_sender_order_id': 42},
      );
      expect(url, contains('fivepost.ru/tracking/42'));
    });
    test('fivepost: без всего -> null', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'fivepost',
        response: {},
        order: {},
      );
      expect(url, isNull);
    });
    test('yandex: custom_tracking_url', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'yandex',
        response: {},
        order: {'custom_tracking_url': 'https://y/x'},
      );
      expect(url, 'https://y/x');
    });
    test('yandex: без custom -> null', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'yandex',
        response: {},
        order: {},
      );
      expect(url, isNull);
    });
    test('неизвестный провайдер -> custom_tracking_url', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'unknown',
        response: {},
        order: {'custom_tracking_url': 'https://u/x'},
      );
      expect(url, 'https://u/x');
    });
    test('неизвестный провайдер без custom -> null', () {
      final url = OrderDetailActions.trackingUrl(
        provider: 'unknown',
        response: {},
        order: {},
      );
      expect(url, isNull);
    });
  });
}
