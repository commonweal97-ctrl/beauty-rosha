import 'dart:convert';

import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body, [int code = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  code,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _estimateData({
  int threshold = 5000,
  String title = 'Доставка',
}) => {
  'free_threshold': threshold,
  'city_lat': 53.23,
  'city_lng': 34.32,
  'title': title,
  'subtitle': '1–2 дня',
  'providers': ['ozon', 'cdek'],
  'delivery_methods': ['pickup-point', 'courier'],
  'courier_unavailable_message': 'Курьер недоступен',
  'delivery_progress': {
    'stage': 'ozon',
    'provider': 'ozon',
    'provider_label': 'Ozon',
    'threshold': 3000,
    'remaining': 1000,
    'progress': 0.66,
    'is_free': false,
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    ApiService.clearCache();
  });

  tearDown(() async {
    ApiService.clearCache();
  });

  test('defaults: Брянск/Россия, не загружен, пустые поля', () {
    final p = CityProvider();
    expect(p.city, 'Брянск');
    expect(p.country, 'Россия');
    expect(p.region, '');
    expect(p.loaded, isFalse);
    expect(p.freeDeliveryThreshold, 0);
    expect(p.cityLat, isNull);
    expect(p.cityLng, isNull);
    expect(p.deliveryEstimate, isNull);
    expect(p.deliveryInfo, isNull);
    expect(p.deliveryMethods, isEmpty);
    expect(p.deliveryProgress, isNull);
    expect(p.courierUnavailableMessage, '');
  });

  test('setFromInit загружает estimate и все серверные поля', () async {
    Uri? estimateUri;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/pickup/estimate') {
          estimateUri = req.url;
          return _json({'success': true, 'data': _estimateData()});
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    final p = CityProvider();
    p.setFromInit('Отрадное', 'Россия', region: 'Брянская область');
    await p.loadDeliveryInfo();

    expect(p.city, 'Отрадное');
    expect(p.country, 'Россия');
    expect(p.region, 'Брянская область');
    expect(p.loaded, isTrue);
    expect(estimateUri?.queryParameters['city'], 'Отрадное');
    expect(estimateUri?.queryParameters['region'], 'Брянская область');
    expect(p.freeDeliveryThreshold, 5000);
    expect(p.cityLat, 53.23);
    expect(p.cityLng, 34.32);
    expect(p.deliveryEstimate, 'Доставка');
    expect(p.deliveryMethods, ['pickup-point', 'courier']);
    expect(p.courierUnavailableMessage, 'Курьер недоступен');
    expect(p.deliveryProgress, isA<DeliveryProgress>());
    expect(p.deliveryProgress?.stage, 'ozon');
    expect(p.deliveryInfo?.title, 'Доставка');
    expect(p.deliveryInfo?.subtitle, '1–2 дня');
    expect(p.deliveryInfo?.city, 'Отрадное');
    expect(p.deliveryInfo?.providers, ['ozon', 'cdek']);
    expect(p.deliveryInfo?.methods, ['pickup-point', 'courier']);
    expect(p.deliveryInfo?.progress?.remaining, 1000);
  });

  test('loadDeliveryInfo: failure не ломает состояние', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': false, 'message': 'boom'}, 500),
      ),
    );

    final p = CityProvider();
    await p.loadDeliveryInfo();
    expect(p.freeDeliveryThreshold, 0);
    expect(p.deliveryInfo, isNull);
    expect(p.deliveryMethods, isEmpty);
  });

  test('loadCity: без prefs берёт город с сервера и пишет prefs', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/city/get') {
          return _json({
            'success': true,
            'data': {'city': 'Казань', 'country': 'Россия'},
          });
        }
        if (req.url.path == '/api/pickup/estimate') {
          return _json({
            'success': true,
            'data': _estimateData(threshold: 7000, title: 'Казань'),
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    final p = CityProvider();
    await p.loadCity();

    expect(p.city, 'Казань');
    expect(p.country, 'Россия');
    expect(p.loaded, isTrue);
    expect(p.freeDeliveryThreshold, 7000);
    expect(p.deliveryInfo?.title, 'Казань');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('city'), 'Казань');
    expect(prefs.getString('country'), 'Россия');
  });

  test('loadCity: saved region + сервер меняет город (не default)', () async {
    SharedPreferences.setMockInitialValues({
      'guest_city': 'Отрадное',
      'guest_country': 'Россия',
      'guest_region': 'Брянская область',
    });
    Uri? estimateUri;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/city/get') {
          return _json({
            'success': true,
            'data': {'city': 'Смоленск', 'country': 'Россия'},
          });
        }
        if (req.url.path == '/api/pickup/estimate') {
          estimateUri = req.url;
          return _json({'success': true, 'data': _estimateData()});
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    final p = CityProvider();
    await p.loadCity();

    expect(p.city, 'Смоленск');
    expect(p.region, 'Брянская область');
    expect(estimateUri?.queryParameters['region'], 'Брянская область');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('city'), 'Смоленск');
  });

  test(
    'loadCity: saved default city не затирается серверным default',
    () async {
      SharedPreferences.setMockInitialValues({
        'guest_city': 'Брянск',
        'guest_country': 'Россия',
      });
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/city/get') {
            return _json({
              'success': true,
              'data': {'city': 'Брянск', 'country': 'Россия'},
            });
          }
          if (req.url.path == '/api/pickup/estimate') {
            return _json({'success': true, 'data': _estimateData()});
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final p = CityProvider();
      await p.loadCity();
      expect(p.city, 'Брянск');
      expect(p.loaded, isTrue);
    },
  );

  test('loadCity: failure API оставляет prefs-город', () async {
    SharedPreferences.setMockInitialValues({
      'guest_city': 'Тула',
      'guest_country': 'Россия',
      'guest_region': 'Тульская область',
    });
    ApiService.setClient(
      MockClient((req) async {
        return _json({'success': false, 'message': 'network'}, 500);
      }),
    );

    final p = CityProvider();
    await p.loadCity();
    expect(p.city, 'Тула');
    expect(p.country, 'Россия');
    expect(p.region, 'Тульская область');
    expect(p.loaded, isTrue);
  });

  test(
    'setCity: сохраняет region при том же городе, пишет prefs и шлёт save',
    () async {
      Map<String, dynamic>? saveBody;
      Uri? estimateUri;
      var deselectCalled = false;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/city/save') {
            saveBody = jsonDecode(req.body) as Map<String, dynamic>;
            return _json({'success': true, 'data': <String, dynamic>{}});
          }
          if (req.url.path == '/api/pickup/deselect') {
            deselectCalled = true;
            return _json({'success': true, 'data': <String, dynamic>{}});
          }
          if (req.url.path == '/api/pickup/estimate') {
            estimateUri = req.url;
            return _json({
              'success': true,
              'data': _estimateData(threshold: 4000, title: 'Отрадное'),
            });
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );

      final p = CityProvider();
      p.setFromInit('Отрадное', 'Россия', region: 'Брянский район');
      await p.setCity('Отрадное', 'Россия');

      expect(p.city, 'Отрадное');
      expect(p.region, 'Брянский район');
      expect(saveBody?['city'], 'Отрадное');
      expect(saveBody?['region'], 'Брянский район');
      expect(deselectCalled, isTrue);
      expect(estimateUri?.queryParameters['region'], 'Брянский район');
      expect(p.freeDeliveryThreshold, 4000);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('guest_city'), 'Отрадное');
      expect(prefs.getString('guest_country'), 'Россия');
      expect(prefs.getString('guest_region'), '');
    },
  );

  test('setCity: новый region перекрывает старый', () async {
    Map<String, dynamic>? saveBody;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/city/save') {
          saveBody = jsonDecode(req.body) as Map<String, dynamic>;
        }
        return _json({'success': true, 'data': _estimateData()});
      }),
    );

    final p = CityProvider();
    p.setFromInit('Отрадное', 'Россия', region: 'Старый');
    await p.setCity('Отрадное', 'Россия', region: 'Новый');

    expect(p.region, 'Новый');
    expect(saveBody?['region'], 'Новый');
  });

  test('setCity: failure save и deselect не мешают обновить город', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/city/save' ||
            req.url.path == '/api/pickup/deselect') {
          return _json({'success': false, 'message': 'fail'}, 500);
        }
        if (req.url.path == '/api/pickup/estimate') {
          return _json({
            'success': true,
            'data': _estimateData(threshold: 1000, title: 'Тверь'),
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    final p = CityProvider();
    await p.setCity('Тверь', 'Россия');
    expect(p.city, 'Тверь');
    expect(p.freeDeliveryThreshold, 1000);
  });

  test('syncWithServer: меняет город и обновляет prefs/estimate', () async {
    Uri? estimateUri;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/city/get') {
          return _json({
            'success': true,
            'data': {'city': 'Сочи', 'country': 'Россия'},
          });
        }
        if (req.url.path == '/api/pickup/estimate') {
          estimateUri = req.url;
          return _json({
            'success': true,
            'data': _estimateData(threshold: 6000, title: 'Сочи'),
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    final p = CityProvider();
    await p.syncWithServer();
    expect(p.city, 'Сочи');
    expect(p.country, 'Россия');
    expect(p.freeDeliveryThreshold, 6000);
    expect(estimateUri?.queryParameters['city'], 'Сочи');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('city'), 'Сочи');
    expect(prefs.getString('country'), 'Россия');
  });

  test('syncWithServer: тот же город/пустой ответ/failure — no-op', () async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        if (req.url.path == '/api/city/get') {
          return _json({
            'success': true,
            'data': {'city': 'Брянск', 'country': 'Россия'},
          });
        }
        return _json({'success': true, 'data': _estimateData()});
      }),
    );

    final p = CityProvider();
    await p.syncWithServer();
    expect(calls, 1);
    expect(p.city, 'Брянск');

    ApiService.clearCache();
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return _json({'success': false, 'message': 'fail'}, 500);
      }),
    );
    await p.syncWithServer();
    expect(calls, 3);
    expect(p.city, 'Брянск');
  });

  test('dispose отменяет уведомления после async-загрузки', () async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': true, 'data': _estimateData()}),
      ),
    );
    final p = CityProvider();
    p.dispose();
    p.setFromInit('Москва', 'Россия');
    await p.loadDeliveryInfo();

    // dispose после async-загрузки не должен бросать
    final p2 = CityProvider();
    final future = p2.loadDeliveryInfo();
    p2.dispose();
    await future;
  });
}
