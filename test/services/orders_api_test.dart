import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/orders_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUp(ApiService.clearCache);
  tearDown(ApiService.clearCache);

  test('cancelPreview: GET + ?order_id + total из data (§2.4)', () async {
    var method = '';
    var uri = '';
    ApiService.setClient(
      MockClient((req) async {
        method = req.method;
        uri = req.url.toString();
        // §2.4: total ВНУТРИ data (код читает data['total'] через CancellationInfo)
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'total': 1234.5, 'items': <dynamic>[]},
          }),
          200,
        );
      }),
    );

    final r = await OrdersApi.cancelPreview(42);

    expect(method, 'GET', reason: '§2.4: GET, было POST → 405');
    expect(uri, contains('order_id=42'), reason: 'order_id в query');
    expect(r.isSuccess, isTrue);
    expect(r.valueOrNull, isNotNull);
    expect(r.valueOrNull!.total, 1234.5, reason: 'total из data (§2.4)');
  });

  test('cancelPreview: success=false → failure, без throw', () async {
    ApiService.setClient(
      MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(jsonEncode({'success': false, 'message': 'Нет'})),
          200,
        ),
      ),
    );
    final r = await OrdersApi.cancelPreview(42);
    expect(r.isFailure, isTrue);
    expect(r.errorOrNull, isNotNull);
  });

  test('cancelPreview: data не Map → ParseError', () async {
    ApiService.setClient(
      MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(jsonEncode({'success': true, 'data': 'oops'})),
          200,
        ),
      ),
    );
    final r = await OrdersApi.cancelPreview(42);
    expect(r.isFailure, isTrue);
  });

  test('cancel: POST + body order_id → success', () async {
    var method = '';
    Map<String, dynamic>? body;
    ApiService.setClient(
      MockClient((req) async {
        method = req.method;
        body = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({'success': true}), 200);
      }),
    );

    final r = await OrdersApi.cancel(42);

    expect(method, 'POST');
    expect(body?['order_id'], 42);
    expect(r.isSuccess, isTrue);
  });

  test('cancel: HTTP 500 → failure ServerError, без throw', () async {
    ApiService.setClient(
      MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(jsonEncode({'success': false, 'message': 'boom'})),
          500,
        ),
      ),
    );
    final r = await OrdersApi.cancel(42);
    expect(r.isFailure, isTrue);
  });

  test('detail: GET ?order_id + data — список (первый = заказ)', () async {
    var uri = '';
    ApiService.setClient(
      MockClient((req) async {
        uri = req.url.toString();
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'success': true,
              'data': [
                {'id': 42, 'status': 'processing'},
                {'id': 1, 'name': 'Товар'},
              ],
            }),
          ),
          200,
        );
      }),
    );

    final r = await OrdersApi.detail(42);
    expect(uri, contains('order_id=42'));
    expect(r.isSuccess, isTrue);
    expect(r.valueOrNull!.length, 2);
    expect(r.valueOrNull!.first['id'], 42);
  });

  test('detail: пустой data -> ParseError', () async {
    ApiService.setClient(
      MockClient((req) async {
        return http.Response(
          jsonEncode({'success': true, 'data': <dynamic>[]}),
          200,
        );
      }),
    );

    final r = await OrdersApi.detail(42);
    expect(r.isFailure, isTrue);
  });

  test('track: GET ?order_id -> Map', () async {
    var uri = '';
    ApiService.setClient(
      MockClient((req) async {
        uri = req.url.toString();
        return http.Response(
          jsonEncode({
            'history': <dynamic>[],
            'estimated_delivery_date': '2026-12-05',
          }),
          200,
        );
      }),
    );

    final r = await OrdersApi.track(42);
    expect(uri, contains('order_id=42'));
    expect(r.isSuccess, isTrue);
    expect(r.valueOrNull!['estimated_delivery_date'], '2026-12-05');
  });

  test('setPaymentMethod: POST order_id + payment_method', () async {
    var body = '';
    ApiService.setClient(
      MockClient((req) async {
        body = req.body;
        return http.Response(jsonEncode({'success': true}), 200);
      }),
    );

    final r = await OrdersApi.setPaymentMethod(42, 'cod');
    expect(body, contains('"order_id":42'));
    expect(body, contains('"payment_method":"cod"'));
    expect(r.isSuccess, isTrue);
  });

  test('setPaymentMethod: success:false -> ServerError', () async {
    ApiService.setClient(
      MockClient((req) async {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({'success': false, 'message': 'Заказ уже оплачен'}),
          ),
          200,
        );
      }),
    );

    final r = await OrdersApi.setPaymentMethod(42, 'cod');
    expect(r.isFailure, isTrue);
  });
}
