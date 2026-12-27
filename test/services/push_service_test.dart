import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/push_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body, [int code = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  code,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

Future<void> _flush() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ApiService.clearCache();
    PushService.onNotificationTap = null;
  });

  tearDown(() {
    PushService.onNotificationTap = null;
    ApiService.clearCache();
  });

  group('extractLink', () {
    final push = PushService();

    test('direct link имеет приоритет', () {
      expect(
        push.extractLink({
          'link': '/product/krem',
          'data': {'link': '/nested'},
          'product_id': 1,
          'category_id': 2,
        }),
        '/product/krem',
      );
    });

    test('пустой direct link -> nested data.link', () {
      expect(
        push.extractLink({
          'link': '',
          'data': {'link': '/catalog?category=3'},
        }),
        '/catalog?category=3',
      );
    });

    test('пустой nested link -> product_id', () {
      expect(
        push.extractLink({
          'data': {'link': ''},
          'product_id': 42,
        }),
        '/product/42',
      );
    });

    test('nested data не Map -> fallback на product_id', () {
      expect(
        push.extractLink({'data': 'oops', 'product_id': 7, 'slug': 'mask'}),
        '/product/mask',
      );
    });

    test('product_id + slug -> /product/slug', () {
      expect(
        push.extractLink({'product_id': 5, 'slug': 'krem-dlya-ruk'}),
        '/product/krem-dlya-ruk',
      );
    });

    test('product_id + product_slug -> /product/product_slug', () {
      expect(
        push.extractLink({'product_id': 5, 'product_slug': 'tonik'}),
        '/product/tonik',
      );
    });

    test('product_id без slug -> /product/{id}', () {
      expect(push.extractLink({'product_id': 99}), '/product/99');
    });

    test('category_id -> /catalog?category={id}', () {
      expect(push.extractLink({'category_id': 12}), '/catalog?category=12');
    });

    test('нет данных -> null', () {
      expect(push.extractLink(<String, dynamic>{}), isNull);
      expect(push.extractLink({'link': ''}), isNull);
    });
  });

  group('handlePayload', () {
    test('null и пустой payload -> ничего не делает', () async {
      final taps = <String>[];
      final posts = <String>[];
      PushService.onNotificationTap = taps.add;
      ApiService.setClient(
        MockClient((req) async {
          posts.add(req.url.path);
          return _json({'success': true});
        }),
      );

      PushService().handlePayload(null);
      PushService().handlePayload('');
      await _flush();

      expect(taps, isEmpty);
      expect(posts, isEmpty);
    });

    test('JSON с link -> callback и push-click (int target_id)', () async {
      final taps = <String>[];
      final posts = <Map<String, dynamic>>[];
      PushService.onNotificationTap = taps.add;
      ApiService.setClient(
        MockClient((req) async {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          posts.add({'path': req.url.path, ...body});
          return _json({'success': true});
        }),
      );

      PushService().handlePayload(
        jsonEncode({
          'link': '/product/krem',
          'type': 'promo',
          'target_id': 42,
          'sent_date': '2026-12-27',
        }),
      );
      await _flush();

      expect(taps, ['/product/krem']);
      expect(posts, [
        {
          'path': '/api/notifications/push-click',
          'type': 'promo',
          'target_id': 42,
          'sent_date': '2026-12-27',
        },
      ]);
    });

    test('target_id строкой парсится в int, нечисловой -> 0', () async {
      final posts = <Map<String, dynamic>>[];
      PushService.onNotificationTap = (_) {};
      ApiService.setClient(
        MockClient((req) async {
          posts.add(jsonDecode(req.body) as Map<String, dynamic>);
          return _json({'success': true});
        }),
      );

      PushService().handlePayload(
        jsonEncode({
          'link': '/a',
          'type': 'promo',
          'target_id': '77',
          'sent_date': '2026-12-27',
        }),
      );
      PushService().handlePayload(
        jsonEncode({
          'link': '/b',
          'type': 'promo',
          'target_id': 'abc',
          'sent_date': '2026-12-27',
        }),
      );
      await _flush();

      expect(posts, hasLength(2));
      expect(posts[0]['target_id'], 77);
      expect(posts[1]['target_id'], 0);
    });

    test('без click-полей -> push-click не отправляется', () async {
      final posts = <String>[];
      PushService.onNotificationTap = (_) {};
      ApiService.setClient(
        MockClient((req) async {
          posts.add(req.url.path);
          return _json({'success': true});
        }),
      );

      PushService().handlePayload(jsonEncode({'link': '/product/x'}));
      PushService().handlePayload(
        jsonEncode({
          'link': '/product/y',
          'type': '',
          'target_id': 1,
          'sent_date': '2026-12-27',
        }),
      );
      PushService().handlePayload(
        jsonEncode({
          'link': '/product/z',
          'type': 'promo',
          'sent_date': '2026-12-27',
        }),
      );
      PushService().handlePayload(
        jsonEncode({
          'link': '/product/w',
          'type': 'promo',
          'target_id': 1,
          'sent_date': '',
        }),
      );
      await _flush();

      expect(posts, isEmpty);
    });

    test('ошибка push-click (400) не бросает и не отменяет переход', () async {
      final taps = <String>[];
      PushService.onNotificationTap = taps.add;
      ApiService.setClient(
        MockClient(
          (req) async => _json({'success': false, 'message': 'bad'}, 400),
        ),
      );

      PushService().handlePayload(
        jsonEncode({
          'link': '/product/err',
          'type': 'promo',
          'target_id': 1,
          'sent_date': '2026-12-27',
        }),
      );
      await _flush();

      expect(taps, ['/product/err']);
    });

    test('nested data.link без прямого link', () async {
      final taps = <String>[];
      PushService.onNotificationTap = taps.add;

      PushService().handlePayload(
        jsonEncode({
          'data': {'link': '/catalog?category=7'},
        }),
      );

      expect(taps, ['/catalog?category=7']);
    });

    test('невалидный JSON-ссылка "/..." и "http..." -> dispatch', () {
      final taps = <String>[];
      PushService.onNotificationTap = taps.add;

      PushService().handlePayload('/product/legacy');
      PushService().handlePayload('https://example.com/promo');

      expect(taps, ['/product/legacy', 'https://example.com/promo']);
    });

    test('невалидный JSON не-ссылка -> игнор', () {
      final taps = <String>[];
      PushService.onNotificationTap = taps.add;

      PushService().handlePayload('plain text');
      PushService().handlePayload('{bad json');

      expect(taps, isEmpty);
    });

    test('JSON-массив и Map без ссылки -> игнор', () {
      final taps = <String>[];
      PushService.onNotificationTap = taps.add;

      PushService().handlePayload(jsonEncode([1, 2, 3]));
      PushService().handlePayload(jsonEncode({'type': 'promo'}));
      PushService().handlePayload(
        jsonEncode({
          'data': {'link': 123},
        }),
      );
      PushService().handlePayload(
        jsonEncode({
          'data': {'link': ''},
        }),
      );

      expect(taps, isEmpty);
    });
  });

  group('processPendingLink', () {
    testWidgets('нет отложенной ссылки -> no-op', (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox.shrink();
          },
        ),
      );
      var calls = 0;
      PushService.onNotificationTap = (_) => calls++;

      PushService.processPendingLink(ctx);

      expect(calls, 0);
    });

    testWidgets('отдаёт отложенную ссылку слушателю и очищает её', (
      tester,
    ) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox.shrink();
          },
        ),
      );
      final push = PushService();
      PushService.onNotificationTap = null;
      push.handlePayload(jsonEncode({'link': '/product/delayed'}));

      final taps = <String>[];
      PushService.onNotificationTap = taps.add;
      PushService.processPendingLink(ctx);
      PushService.processPendingLink(ctx);

      expect(taps, ['/product/delayed']);
    });

    testWidgets(
      'без слушателя -> fallback в DeepLinkHandler, неверный URI игнор',
      (tester) async {
        late BuildContext ctx;
        await tester.pumpWidget(
          Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox.shrink();
            },
          ),
        );
        final push = PushService();
        PushService.onNotificationTap = null;

        push.handlePayload(jsonEncode({'link': '/product/fallback'}));
        PushService.processPendingLink(ctx);

        push.handlePayload(jsonEncode({'link': 'http://[bad'}));
        PushService.processPendingLink(ctx);

        // Повторный вызов после очистки — безопасный no-op.
        PushService.processPendingLink(ctx);
      },
    );
  });

  group('syncToken / deleteToken', () {
    test('syncToken без токена не шлёт запрос', () async {
      var calls = 0;
      ApiService.setClient(
        MockClient((req) async {
          calls++;
          return _json({'success': true});
        }),
      );

      expect(PushService().fcmToken, isNull);
      await PushService().syncToken();

      expect(calls, 0);
    });

    test(
      'deleteToken удаляет fcm_token из prefs и не бросает без init',
      () async {
        SharedPreferences.setMockInitialValues({'fcm_token': 'old-token'});
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('fcm_token'), 'old-token');

        await PushService().deleteToken();

        expect(prefs.getString('fcm_token'), isNull);
        expect(PushService().fcmToken, isNull);
      },
    );

    test('singleton: PushService() возвращает один экземпляр', () {
      expect(identical(PushService(), PushService()), isTrue);
    });
  });
}
