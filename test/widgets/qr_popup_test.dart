import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/core/navigation.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/qr_popup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';

http.Response _json(Object body, [int code = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  code,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

class _QrBonus extends BonusProvider {
  _QrBonus({this.balanceValue = 0, this.throwOnLoad = false});

  final int balanceValue;
  final bool throwOnLoad;
  int loadCalls = 0;

  @override
  int get balance => balanceValue;

  @override
  Future<void> loadBalance({bool forceRefresh = false}) async {
    loadCalls++;
    if (throwOnLoad) throw Exception('boom');
  }
}

class _ApiMock {
  Map<String, dynamic> status = {'success': true, 'data': <String, dynamic>{}};
  Map<String, dynamic> activate = {
    'success': true,
    'data': <String, dynamic>{},
  };
  Map<String, dynamic> payment = {'success': true, 'data': <String, dynamic>{}};
  Map<String, dynamic> refresh = {'success': true, 'data': <String, dynamic>{}};
  int statusCode = 200;
  int activateCode = 200;
  int paymentCode = 200;
  int refreshCode = 200;
  final List<String> calls = [];

  void install() {
    ApiService.setClient(
      MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        switch (req.url.path) {
          case '/api/loyalty/status':
            return _json(status, statusCode);
          case '/api/loyalty/activate':
            return _json(activate, activateCode);
          case '/api/loyalty/create-payment':
            return _json(payment, paymentCode);
          case '/api/auth/refresh-token':
            return _json(refresh, refreshCode);
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
  }
}

Widget _app({
  required _QrBonus bonus,
  bool loggedIn = true,
  String currency = 'RUB',
  double rate = 1,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(
        value: FakeAuth(isLoggedIn: loggedIn),
      ),
      ChangeNotifierProvider<BonusProvider>.value(value: bonus),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency(currency, rate),
      ),
    ],
    child: MaterialApp(
      navigatorKey: appNavigatorKey,
      theme: testTheme(),
      home: Scaffold(
        body: Builder(
          builder: (ctx) => Center(
            child: ElevatedButton(
              onPressed: () => QrPopup.show(ctx),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _openQr(
  WidgetTester tester, {
  _QrBonus? bonus,
  bool loggedIn = true,
  String currency = 'RUB',
  double rate = 1,
}) async {
  await tester.pumpWidget(
    _app(
      bonus: bonus ?? _QrBonus(),
      loggedIn: loggedIn,
      currency: currency,
      rate: rate,
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Finder _activateButton() => find.descendant(
  of: find.byType(QrPopup),
  matching: find.byType(ElevatedButton),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ApiService.clearCache();
  });

  tearDown(ApiService.clearCache);

  testWidgets('show: гость -> LoginScreen', (tester) async {
    final bonus = _QrBonus();
    await _openQr(tester, bonus: bonus, loggedIn: false);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(QrPopup), findsNothing);
    expect(bonus.loadCalls, 0);
  });

  testWidgets('show: авторизован -> шит с загрузкой, потом карта и баланс', (
    tester,
  ) async {
    final completer = Completer<http.Response>();
    ApiService.setClient(
      MockClient((req) {
        if (req.url.path == '/api/loyalty/status') return completer.future;
        return Future.value(
          _json({'success': true, 'data': <String, dynamic>{}}),
        );
      }),
    );
    final bonus = _QrBonus(balanceValue: 250);

    await tester.pumpWidget(_app(bonus: bonus));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(QrPopup), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(
      _json({
        'success': true,
        'data': {'card_number': '1234 5678', 'has_card': true},
      }),
    );
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('1234 5678'), findsOneWidget);
    expect(find.text('Покажите код на кассе для скидки'), findsOneWidget);
    expect(find.text('Бонусный баланс'), findsOneWidget);
    expect(find.text('250'), findsOneWidget);
    expect(bonus.loadCalls, 1);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('cached_qr_card'), '1234 5678');
  });

  testWidgets('нет карты: условия, цены и кнопка активации', (tester) async {
    final api = _ApiMock()
      ..status = {
        'success': true,
        'data': {'has_card': false},
      };
    api.install();
    await _openQr(tester, bonus: _QrBonus());

    expect(find.text('У вас пока нет Б·Карты'), findsOneWidget);
    expect(find.text('Уникальные цены на все товары'), findsOneWidget);
    expect(find.byIcon(Icons.credit_card_off), findsOneWidget);
    expect(
      find.textContaining('Соберите заказ от 5000', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('активируйте мгновенно за 499', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('Активировать за 499', findRichText: true),
      findsOneWidget,
    );
    expect(_activateButton(), findsOneWidget);
  });

  testWidgets('нет карты: валюта BYN — конвертация и символ', (tester) async {
    final api = _ApiMock()
      ..status = {
        'success': true,
        'data': {'has_card': false},
      };
    api.install();
    await _openQr(tester, bonus: _QrBonus(), currency: 'BYN', rate: 2.0);

    expect(
      find.textContaining('Соберите заказ от 2500', findRichText: true),
      findsOneWidget,
    );
    // 249.50 встречается дважды: «Или активируйте мгновенно за ...» и «Активировать за ...»
    expect(find.textContaining('249.50', findRichText: true), findsWidgets);
  });

  testWidgets('is_guest: просьба авторизоваться', (tester) async {
    final api = _ApiMock()
      ..status = {
        'success': true,
        'data': {'is_guest': true},
      };
    api.install();
    await _openQr(tester, bonus: _QrBonus());

    expect(find.text('Авторизуйтесь для доступа к Б·Карте'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
  });

  testWidgets('ошибка загрузки без кэша -> текст ошибки', (tester) async {
    _ApiMock().install();
    await _openQr(tester, bonus: _QrBonus(throwOnLoad: true));

    expect(find.textContaining('Ошибка:'), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
  });

  testWidgets('ошибка загрузки с cached_qr_card -> карта из кэша', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'cached_qr_card': '9999 0000'});
    _ApiMock().install();
    await _openQr(tester, bonus: _QrBonus(balanceValue: 0, throwOnLoad: true));

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('9999 0000'), findsOneWidget);
    expect(find.textContaining('Ошибка:'), findsNothing);
  });

  testWidgets('активация: успех без оплаты -> перезагрузка и карта', (
    tester,
  ) async {
    final api = _ApiMock()
      ..status = {
        'success': true,
        'data': {'has_card': false},
      };
    final bonus = _QrBonus();
    api.install();

    await _openQr(tester, bonus: bonus);
    // После активации status вернёт карту.
    api
      ..activate = {
        'success': true,
        'data': {'need_payment': false},
      }
      ..status = {
        'success': true,
        'data': {'card_number': '5555 6666', 'has_card': true},
      };

    await tester.tap(_activateButton());
    await tester.pumpAndSettle();

    expect(find.text('5555 6666'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(api.calls, contains('POST /api/loyalty/activate'));
    expect(api.calls.where((c) => c == 'GET /api/loyalty/status').length, 2);
    expect(bonus.loadCalls, 2);
  });

  testWidgets('активация: ошибка -> текст ошибки', (tester) async {
    final api = _ApiMock()
      ..status = {
        'success': true,
        'data': {'has_card': false},
      }
      ..activate = {'success': false, 'message': 'Нельзя активировать'}
      ..activateCode = 400;
    api.install();
    await _openQr(tester, bonus: _QrBonus());

    await tester.tap(_activateButton());
    await tester.pumpAndSettle();

    expect(find.textContaining('Ошибка:'), findsOneWidget);
    expect(find.textContaining('Нельзя активировать'), findsOneWidget);
  });

  testWidgets('активация: need_payment -> ошибка create-payment', (
    tester,
  ) async {
    final api = _ApiMock()
      ..status = {
        'success': true,
        'data': {'has_card': false},
      }
      ..activate = {'success': true, 'need_payment': true}
      ..payment = {'success': false, 'message': 'Платёж недоступен'}
      ..paymentCode = 400;
    api.install();
    await _openQr(tester, bonus: _QrBonus());

    await tester.tap(_activateButton());
    await tester.pumpAndSettle();

    expect(find.textContaining('Платёж недоступен'), findsOneWidget);
    expect(api.calls, contains('POST /api/loyalty/create-payment'));
  });

  testWidgets('активация: need_payment -> data не Map -> ошибка', (
    tester,
  ) async {
    final api = _ApiMock()
      ..status = {
        'success': true,
        'data': {'has_card': false},
      }
      ..activate = {'success': true, 'need_payment': true}
      ..payment = {'success': true, 'data': 'oops'};
    api.install();
    await _openQr(tester, bonus: _QrBonus());

    await tester.tap(_activateButton());
    await tester.pumpAndSettle();

    expect(find.text('Ошибка: Ошибка создания платежа'), findsOneWidget);
  });

  testWidgets('активация invoice: шит закрывается + snackbar', (tester) async {
    final api = _ApiMock()
      ..status = {
        'success': true,
        'data': {'has_card': false},
      }
      ..activate = {'success': true, 'need_payment': true}
      ..payment = {
        'success': true,
        'data': {'order_id': 5, 'payment_method': 'invoice'},
      };
    api.install();
    await _openQr(tester, bonus: _QrBonus());

    await tester.tap(_activateButton());
    await tester.pumpAndSettle();

    expect(find.byType(QrPopup), findsNothing);
    expect(
      find.textContaining('Заявка на активацию Б·Карты принята'),
      findsOneWidget,
    );
    expect(api.calls, isNot(contains('POST /api/auth/refresh-token')));
  });

  testWidgets('активация card без токена -> ошибка авторизации', (
    tester,
  ) async {
    final api = _ApiMock()
      ..status = {
        'success': true,
        'data': {'has_card': false},
      }
      ..activate = {'success': true, 'need_payment': true}
      ..payment = {
        'success': true,
        'data': {'order_id': 5, 'payment_method': 'card'},
      }
      ..refresh = {'success': true, 'data': <String, dynamic>{}};
    api.install();
    await _openQr(tester, bonus: _QrBonus());

    await tester.tap(_activateButton());
    await tester.pumpAndSettle();

    expect(api.calls, contains('POST /api/auth/refresh-token'));
    expect(
      find.textContaining('Ошибка авторизации. Перезайдите в приложение'),
      findsOneWidget,
    );
    // Дать баннеру исчезнуть (таймер 3.6с).
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
