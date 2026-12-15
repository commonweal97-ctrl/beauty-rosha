// test/screens/profile/order_detail_actions_test.dart
import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/models/cancellation_info.dart';
import 'package:beauty_rosha/models/tracking_data.dart';
import 'package:beauty_rosha/screens/profile/order_detail_actions.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  group('API-обёртки', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      ApiService.clearCache();
      await ApiService.clearSession();
    });

    tearDown(ApiService.resetClient);

    test('cancelPreview: success -> Outcome.success(CancellationInfo)', () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response(
            '{"success":true,"data":{"fee":0,"refund":1000,"currency":"RUB","is_free":true,"payment_status":"paid"}}',
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final out = await OrderDetailActions.cancelPreview(42);
      expect(out.isSuccess, isTrue);
      expect(out.valueOrNull, isA<CancellationInfo>());
      expect(out.valueOrNull!.refund, 1000);
    });

    test('cancelPreview: 500 -> Outcome.failure', () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response(
            '{"success":false,"message":"Ошибка"}',
            500,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final out = await OrderDetailActions.cancelPreview(42);
      expect(out.isFailure, isTrue);
      expect(out.errorOrNull, isA<ServerError>());
    });

    test('cancel: 200 success -> Outcome.success(null)', () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response('{"success":true}', 200);
        }),
      );
      final out = await OrderDetailActions.cancel(42);
      expect(out.isSuccess, isTrue);
    });

    test('cancel: 403 -> Outcome.failure', () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response(
            '{"success":false,"message":"Чужой заказ"}',
            403,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final out = await OrderDetailActions.cancel(42);
      expect(out.isFailure, isTrue);
    });

    test('setCod: POST body {order_id, payment_method:cod}', () async {
      String? seenBody;
      ApiService.setClient(
        MockClient((req) async {
          seenBody = req.body;
          return http.Response('{"success":true}', 200);
        }),
      );
      final out = await OrderDetailActions.setCod(42);
      expect(out.isSuccess, isTrue);
      expect(seenBody, contains('"order_id":42'));
      expect(seenBody, contains('"payment_method":"cod"'));
    });

    test('setCod: 400 -> Outcome.failure', () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response(
            '{"success":false,"message":"Нельзя"}',
            400,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final out = await OrderDetailActions.setCod(42);
      expect(out.isFailure, isTrue);
    });

    test('track: 200 -> Outcome.success(TrackingData)', () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response(
            '{"success":true,"provider":"cdek","history":[{"date":"2026-12-01","time":"10:00","title":"Принят","city":"Москва"}],"tracking_url":"https://cdek/x","estimated_delivery_date":"2026-12-05","cdek_number":"123"}',
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final out = await OrderDetailActions.track(42);
      expect(out.isSuccess, isTrue);
      expect(out.valueOrNull, isA<TrackingData>());
      expect(out.valueOrNull!.history.length, 1);
      expect(out.valueOrNull!.cdekNumber, '123');
    });

    test('track: 500 -> Outcome.failure', () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response(
            '{"success":false,"message":"Ошибка"}',
            500,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final out = await OrderDetailActions.track(42);
      expect(out.isFailure, isTrue);
    });

    test('refreshPaymentToken: refresh вернул токен -> success', () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response(
            '{"success":true,"remember_token":"new-tok"}',
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final out = await OrderDetailActions.refreshPaymentToken();
      expect(out.isSuccess, isTrue);
      expect(out.valueOrNull, 'new-tok');
    });

    test('refreshPaymentToken: пустой токен -> failure', () async {
      ApiService.setClient(
        MockClient((req) async {
          return http.Response('{"success":false}', 401);
        }),
      );
      final out = await OrderDetailActions.refreshPaymentToken();
      expect(out.isFailure, isTrue);
    });
  });
}
