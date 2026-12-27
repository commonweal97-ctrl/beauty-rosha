import 'dart:convert';

import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ApiService.clearCache();
    await ApiService.clearSession();
  });

  test('setFromInitiate: total/bonus/methods/limits', () {
    final p = CheckoutProvider();
    p.setFromInitiate(<String, dynamic>{
      'total': 1500,
      'bonus_available': 90,
      'methods_available': ['card', 'podeli', 'yandex_split'],
      'limits': {'podeli_max': 30000, 'split_max': 50000},
    });
    expect(p.serverTotal, 1500.0);
    expect(p.bonusAvailable, 90);
    expect(p.methodsAvailable, ['card', 'podeli', 'yandex_split']);
    expect(p.limits, {'podeli_max': 30000, 'split_max': 50000});
  });

  test('setFromInitiate: bonus_max -> bonusMax', () {
    final p = CheckoutProvider();
    p.setFromInitiate(<String, dynamic>{'bonus_max': 500});
    expect(p.bonusMax, 500);
  });

  test('setFromInitiate: bonus_max отсутствует -> bonusMax null', () {
    final p = CheckoutProvider();
    p.setFromInitiate(<String, dynamic>{});
    expect(p.bonusMax, isNull);
  });

  test('setFromInitiate: methods_meta -> methodsMeta', () {
    final p = CheckoutProvider();
    p.setFromInitiate(<String, dynamic>{
      'methods_meta': [
        {'id': 'card', 'available': true, 'limit': null, 'reason': null},
        {'id': 'podeli', 'available': false, 'limit': 30000, 'reason': 'limit'},
      ],
    });
    expect(p.methodsMeta, isNotNull);
    expect(p.methodsMeta!.length, 2);
    expect(p.methodsMeta![1]['id'], 'podeli');
    expect(p.methodsMeta![1]['available'], false);
    expect(p.methodsMeta![1]['reason'], 'limit');
  });

  test(
    'setFromInitiate: delivery -> serverDelivery + effectiveDeliveryCost',
    () {
      final p = CheckoutProvider();
      p.setFromInitiate(<String, dynamic>{
        'delivery': {
          'cost': 300,
          'free_threshold': 2000,
          'provider': 'courier',
          'is_free': false,
        },
      });
      expect(p.serverDelivery, isNotNull);
      expect(p.serverDelivery!['cost'], 300);
      expect(p.serverDelivery!['free_threshold'], 2000);
      expect(p.serverDelivery!['provider'], 'courier');
      expect(p.serverDelivery!['is_free'], false);
      expect(p.effectiveDeliveryCost, 300.0);
    },
  );

  test(
    'setFromInitiate: delivery отсутствует -> effectiveDeliveryCost = _deliveryCost',
    () {
      final p = CheckoutProvider();
      p.setDeliveryCost(150);
      p.setFromInitiate(<String, dynamic>{});
      expect(p.serverDelivery, isNull);
      expect(p.effectiveDeliveryCost, 150.0);
    },
  );

  test('setFromInitiate: methods_meta отсутствует -> methodsMeta null', () {
    final p = CheckoutProvider();
    p.setFromInitiate(<String, dynamic>{});
    expect(p.methodsMeta, isNull);
  });

  test('setFromInitiate: старый бэкенд (пусто) -> null', () {
    final p = CheckoutProvider();
    p.setFromInitiate(<String, dynamic>{});
    expect(p.serverTotal, isNull);
    expect(p.bonusAvailable, isNull);
    expect(p.methodsAvailable, isNull);
    expect(p.limits, isNull);
  });

  test('ensureDraft: initiate -> orderId + serverTotal', () async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/orders/initiate') {
          return http.Response(
            '{"success":true,"order_id":42,"data":{"total":1000,"bonus_available":50,"methods_available":["card"],"limits":{"podeli_max":30000}}}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{"success":true,"data":{}}', 200);
      }),
    );
    final p = CheckoutProvider();
    final ok = await p.ensureDraft([1, 2]);
    expect(ok, isTrue);
    expect(p.orderId, 42);
    expect(p.serverTotal, 1000.0);
    expect(p.bonusAvailable, 50);
    expect(p.methodsAvailable, ['card']);
  });

  test(
    'ensureDraft: _orderId есть + тот же выбор + forceRecalc=false -> no-op (без POST)',
    () async {
      var postCount = 0;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/orders/initiate') {
            postCount++;
            return http.Response(
              '{"success":true,"order_id":99,"data":{"total":1}}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{"success":true,"data":{}}', 200);
        }),
      );
      final p = CheckoutProvider();
      await p.ensureDraft([1]); // первый POST
      expect(postCount, 1);
      await p.ensureDraft([1]); // no-op (orderId есть)
      expect(postCount, 1);
      await p.ensureDraft([1], forceRecalc: true); // второй POST
      expect(postCount, 2);
    },
  );

  test('ensureDraft: смена productIds -> POST (не no-op)', () async {
    var postCount = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/orders/initiate') {
          postCount++;
          return http.Response(
            '{"success":true,"order_id":77,"data":{"total":1}}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{"success":true,"data":{}}', 200);
      }),
    );
    final p = CheckoutProvider();
    await p.ensureDraft([1]); // POST #1
    expect(postCount, 1);
    await p.ensureDraft([1, 2]); // выбор изменился -> POST #2
    expect(postCount, 2);
    await p.ensureDraft([1, 2]); // тот же выбор -> no-op
    expect(postCount, 2);
  });

  test('setCourierData: address.length > 3 -> courierReady=true', () {
    final p = CheckoutProvider();
    p.setCourierData({'address': 'ул. Ленина, 1'});
    expect(p.courierReady, isTrue);
    expect(p.courierAddress, 'ул. Ленина, 1');

    p.setCourierData({'address': 'ул'});
    expect(p.courierReady, isFalse);
  });

  test(
    'setDeliveryMethod: courier -> deliveryCost=0; pickup-store -> point null',
    () {
      final p = CheckoutProvider();
      p.setDeliveryMethod('courier');
      expect(p.deliveryCost, 0);
      p.setDeliveryMethod('pickup-store');
      expect(p.selectedPickupPoint, isNull);
    },
  );

  test('ensureDraft: items фильтруются по product_ids', () async {
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/orders/initiate') {
          body = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            '{"success":true,"order_id":42,"data":{"total":1000}}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{"success":true,"data":{}}', 200);
      }),
    );
    final p = CheckoutProvider();
    final ok = await p.ensureDraft(
      const [2, 3],
      items: const [
        {'product_id': 1, 'quantity': 5},
        {'product_id': 2, 'quantity': 2},
        {'product_id': 3, 'quantity': 3},
      ],
    );
    expect(ok, isTrue);
    expect(body?['product_ids'], [2, 3]);
    expect(body?['items'], [
      {'product_id': 2, 'quantity': 2},
      {'product_id': 3, 'quantity': 3},
    ]);
  });

  test(
    'ensureDraft: items прошлого вызова не переносятся в новый выбор',
    () async {
      final bodies = <Map<String, dynamic>>[];
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/orders/initiate') {
            bodies.add(jsonDecode(req.body) as Map<String, dynamic>);
            return http.Response(
              '{"success":true,"order_id":42,"data":{"total":1000}}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('{"success":true,"data":{}}', 200);
        }),
      );
      final p = CheckoutProvider();
      await p.ensureDraft(
        const [1],
        items: const [
          {'product_id': 1, 'quantity': 2},
        ],
      );
      await p.ensureDraft(const [2], forceRecalc: true);
      await p.recalcWithBonus();

      expect(bodies, hasLength(3));
      expect(bodies[0]['items'], [
        {'product_id': 1, 'quantity': 2},
      ]);
      expect(bodies[1].containsKey('items'), isFalse);
      expect(bodies[2].containsKey('items'), isFalse);
      expect(bodies[2]['product_ids'], [2]);
    },
  );
}
