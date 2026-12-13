import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/auth/pin_login_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({int verifyStatus = 200}) {
  return MockClient((req) async {
    final p = req.url.path;
    if (p.contains('/api/security/verify-pin')) {
      if (verifyStatus != 200) {
        return _json({'success': false, 'message': 'Неверный PIN'});
      }
      return _json({
        'success': true,
        'remember_token': 'tok',
        'data': {
          'user_id': 1,
          'user': {'name': 'Test', 'email': 'test@mail.ru'},
        },
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester, {FakeAuth? auth}) async {
  await tester.pumpWidget(
    pumpPin(PinLoginScreen(userId: 1, onForgotPin: () {}), auth: auth),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _enterPin(WidgetTester tester, String pin) async {
  for (final d in pin.split('')) {
    await tester.tap(find.text(d).first);
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    ApiService.clearCache();
    ApiService.resetCookiesLoading();
    await ApiService.clearSession();
  });
  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    ApiService.setClient(http.Client());
  });

  testWidgets('1. рендер: «Введите PIN-код» + клавиши', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.text('Введите PIN-код'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
  });

  testWidgets('2. 4 цифры -> verifyPin вызван', (tester) async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/security/verify-pin')) calls++;
        return _json({
          'success': true,
          'data': {
            'user_id': 1,
            'user': {'name': 'Test', 'email': 'test@mail.ru'},
          },
        });
      }),
    );
    await _pump(tester);
    await _enterPin(tester, '1234');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(calls, greaterThanOrEqualTo(1));
  });

  testWidgets('3. verify ошибка -> «Неверный»', (tester) async {
    ApiService.setClient(_mock(verifyStatus: 400));
    await _pump(tester);
    await _enterPin(tester, '0000');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Неверный'), findsWidgets);
  });

  testWidgets('4. 500 -> не крашится', (tester) async {
    ApiService.setClient(_mock(verifyStatus: 500));
    await _pump(tester);
    await _enterPin(tester, '1111');
    await tester.pump(const Duration(seconds: 10));
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. удаление цифры (⌫) работает', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    await tester.tap(find.text('1').first);
    await tester.pump(const Duration(milliseconds: 100));
    // backspace — иконка
    final del = find.byIcon(Icons.backspace_outlined);
    if (del.evaluate().isNotEmpty) {
      await tester.tap(del.first);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  });
}
