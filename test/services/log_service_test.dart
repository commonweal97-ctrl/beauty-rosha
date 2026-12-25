import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/log_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(ApiService.clearCache);
  tearDown(ApiService.clearCache);

  test('logAction: POST /api/log/action с action/entity/payload', () async {
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/log/action')) {
          body = jsonDecode(req.body) as Map<String, dynamic>;
        }
        return _json({'success': true});
      }),
    );

    await LogService.logAction(
      'order_created',
      entityType: 'order',
      entityId: 42,
      payload: {'total': 100},
    );

    expect(body?['action'], 'order_created');
    expect(body?['entity_type'], 'order');
    expect(body?['entity_id'], 42);
    expect(body?['payload'], {'total': 100});
  });

  test(
    'logAction: default entityType=product, пустые entity_id/payload',
    () async {
      Map<String, dynamic>? body;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path.endsWith('/api/log/action')) {
            body = jsonDecode(req.body) as Map<String, dynamic>;
          }
          return _json({'success': true});
        }),
      );

      await LogService.logAction('add_to_cart', entityId: 7);

      expect(body?['action'], 'add_to_cart');
      expect(body?['entity_type'], 'product');
      expect(body?['entity_id'], 7);
      expect(body?.containsKey('payload'), isFalse);
    },
  );

  test('logAction: ошибка API — silent (не бросает)', () async {
    ApiService.setClient(
      MockClient((_) async => _json({'success': false}, 500)),
    );

    await expectLater(LogService.logAction('x'), completes);
  });
}
