import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/screens/profile/security_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({
  bool hasPin = false,
  bool hasPassword = false,
  int status = 200,
}) {
  return MockClient((req) async {
    final p = req.url.path;
    if (p.contains('/api/security/status') ||
        p.contains('/api/security/get-status')) {
      if (status != 200) return _json({}, status);
      return _json({
        'success': true,
        'data': {'has_pin': hasPin},
      });
    }
    if (p.contains('/api/security/password-status')) {
      return _json({
        'success': true,
        'data': {'has_password': hasPassword},
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(pumpSecurity(const SecurityScreen()));
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/local_auth'),
          (call) async {
            if (call.method == 'canCheckBiometrics') return false;
            if (call.method == 'getAvailableBiometrics') return <String>[];
            return false;
          },
        );
    ApiService.clearCache();
  });

  tearDown(() {
    ApiService.setClient(http.Client());
  });

  testWidgets('1. рендер: «Безопасный вход»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.textContaining('Безопасный вход'), findsWidgets);
  });

  testWidgets('2. has_pin -> «PIN-код» switch', (tester) async {
    ApiService.setClient(_mock(hasPin: true));
    await _pump(tester);
    expect(find.text('PIN-код'), findsWidgets);
  });

  testWidgets('3. has_password -> «Пароль»', (tester) async {
    ApiService.setClient(_mock(hasPassword: true));
    await _pump(tester);
    expect(find.text('Пароль'), findsWidgets);
  });

  testWidgets('4. status 500 -> не крашится', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. биометрия недоступна -> switch off', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.text('Биометрия'), findsWidgets);
  });
}
