
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/auth/otp_screen.dart';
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

http.Client _mock({int verifyStatus = 200, void Function(Uri)? onRequest}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    final p = req.url.path;
    if (p == '/api/auth/verify-otp') {
      if (verifyStatus != 200) {
        return _json({'success': false, 'message': 'Неверный код'}, 200);
      }
      return _json({
        'success': true,
        'remember_token': 'tok123',
        'data': {
          'user_id': 1,
          'user': {'name': 'Test', 'email': 'test@mail.ru', 'phone': '+7'},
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
  await tester.pumpWidget(
    pumpOtp(
      const OtpScreen(userId: 1, email: 'test@mail.ru'),
      auth: auth,
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _enterCode(WidgetTester tester, String code) async {
  final fields = find.byType(TextField);
  for (var i = 0; i < code.length; i++) {
    await tester.enterText(fields.at(i), code[i]);
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/local_auth'),
      (call) async => false,
    );
    ApiService.clearCache();
  });

  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    ApiService.setClient(http.Client());
  });

  Future<void> disposeTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('1. рендер: 6 полей + «Подтвердить код»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.byType(TextField), findsNWidgets(6));
    expect(find.text('Подтвердить код'), findsWidgets);
    await disposeTree(tester);
  });

  testWidgets('2. пустой код -> кнопка disabled', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    final btn = tester.widget<ElevatedButton>(
      find.byType(ElevatedButton).first,
    );
    expect(btn.onPressed, isNull);
    await disposeTree(tester);
  });

  testWidgets('3. verify успех -> setLoggedIn', (tester) async {
    ApiService.setClient(_mock());
    final auth = FakeAuth();
    await _pump(tester, auth: auth);
    await _enterCode(tester, '123456');
    await tester.tap(find.text('Подтвердить код').first);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(auth.setLoggedInCount, 1);
    await disposeTree(tester);
  });

  testWidgets('4. verify ошибка -> «Неверный код»', (tester) async {
    ApiService.setClient(_mock(verifyStatus: 400));
    await _pump(tester);
    await _enterCode(tester, '000000');
    final btn = tester.widget<ElevatedButton>(
      find.byType(ElevatedButton).first,
    );
    expect(btn.onPressed, isNotNull, reason: 'код собран (6 цифр)');
    await tester.tap(find.text('Подтвердить код').first);
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('Неверный код'), findsWidgets);
    await disposeTree(tester);
  });

  testWidgets('5. таймер: текст повторной отправки', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    // таймер стартует; текст «Отправить повторно» или секунды
    expect(find.textContaining('Отправить'), findsWidgets);
    await disposeTree(tester);
  });
}
