import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/auth/login_screen.dart';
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

http.Client _mock({
  bool exists = true,
  int checkUserStatus = 200,
  void Function(Uri url)? onRequest,
}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    final p = req.url.path;
    if (p == '/api/auth/check-user') {
      if (checkUserStatus != 200) return _json({}, checkUserStatus);
      return _json({
        'success': true,
        'data': {'exists': exists, 'user_id': 1, 'has_email': true},
      });
    }
    if (p == '/api/auth/check') {
      return _json({
        'success': true,
        'data': {
          'user_email': 'test@mail.ru',
          'has_email': true,
          'user_name': 'Test',
          'methods': {'pin': false},
        },
      });
    }
    if (p == '/api/auth/send-otp') {
      return _json({
        'success': true,
        'data': {'ok': true},
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester, {FakeAuth? auth}) async {
  await tester.pumpWidget(pumpLogin(const LoginScreen(), auth: auth));
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _switchToEmail(WidgetTester tester) async {
  await tester.tap(find.text('Почта'));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _enterEmail(WidgetTester tester, String email) async {
  final field = find.byType(TextField);
  expect(field, findsWidgets);
  await tester.enterText(field.first, email);
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // local_auth плагин: в тестах отвечаем false (иначе hasBiometrics висит)
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/local_auth'),
          (call) async {
            switch (call.method) {
              case 'canCheckBiometrics':
                return false;
              case 'getAvailableBiometrics':
              case 'deviceSupportsBiometrics':
                return <String>[];
              default:
                return null;
            }
          },
        );
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    ApiService.clearCache();
  });

  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    ApiService.setClient(http.Client());
  });

  testWidgets('1. рендер: табы «Телефон»/«Почта»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.text('Телефон'), findsWidgets);
    expect(find.text('Почта'), findsWidgets);
  });

  testWidgets('2. пустой email -> кнопка disabled', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    await _switchToEmail(tester);
    final btn = tester.widget<ElevatedButton>(
      find.byType(ElevatedButton).first,
    );
    expect(btn.onPressed, isNull);
  });

  testWidgets('3. check-user 500 -> «Ошибка соединения»', (tester) async {
    ApiService.setClient(_mock(checkUserStatus: 500));
    await _pump(tester);
    await _switchToEmail(tester);
    await _enterEmail(tester, 'test@mail.ru');
    await tester.tap(find.byType(ElevatedButton).first);
    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('Ошибка'), findsWidgets);
  });

  testWidgets('4. exists=false -> RegisterScreen', (tester) async {
    ApiService.setClient(_mock(exists: false));
    await _pump(tester);
    await _switchToEmail(tester);
    await _enterEmail(tester, 'new@mail.ru');
    await tester.tap(find.byType(ElevatedButton).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    // RegisterScreen — ищем по тексту «Регистрация» или тип
    expect(find.textContaining('Регистрац'), findsWidgets);
  });

  testWidgets('5. exists=true -> sendOtp -> OtpScreen', (tester) async {
    var otpSent = false;
    ApiService.setClient(
      MockClient((req) async {
        final p = req.url.path;
        if (p == '/api/auth/check-user') {
          return _json({
            'success': true,
            'data': {'exists': true, 'user_id': 1, 'has_email': true},
          });
        }
        if (p == '/api/auth/check') {
          return _json({
            'success': true,
            'data': {
              'user_email': 'test@mail.ru',
              'has_email': true,
              'user_name': 'Test',
              'methods': {'pin': false},
            },
          });
        }
        if (p == '/api/auth/send-otp') {
          otpSent = true;
          return _json({
            'success': true,
            'data': {'ok': true},
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await _pump(tester);
    await _switchToEmail(tester);
    await _enterEmail(tester, 'test@mail.ru');
    await tester.pump(const Duration(milliseconds: 200));
    final btn = tester.widget<ElevatedButton>(find.byType(ElevatedButton).last);
    expect(btn.onPressed, isNotNull, reason: 'кнопка должна быть активна');
    await tester.tap(find.byType(ElevatedButton).last);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(otpSent, isTrue);
    // OtpScreen заводит Timer.periodic (отсчёт) — гасим дерево
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
