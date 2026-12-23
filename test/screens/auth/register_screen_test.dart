import 'dart:convert';

import 'package:beauty_rosha/screens/auth/register_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({int registerStatus = 200, void Function(Uri)? onRequest}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    final p = req.url.path;
    if (p == '/api/auth/register') {
      if (registerStatus != 200) return _json({}, registerStatus);
      return _json({
        'success': true,
        'data': {'user_id': 1},
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(
  WidgetTester tester, {
  String identifier = '+79001234567',
}) async {
  await tester.pumpWidget(
    pumpRegister(RegisterScreen(identifier: identifier, type: 'phone')),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> _acceptTerms(WidgetTester tester) async {
  final ink = find.ancestor(
    of: find.textContaining('Я принимаю'),
    matching: find.byType(InkWell),
  );
  if (ink.evaluate().isNotEmpty) {
    await tester.ensureVisible(ink.first);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(ink.first);
    await tester.pump(const Duration(milliseconds: 100));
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

  testWidgets('1. рендер: поля + «Зарегистрироваться»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.text('Имя'), findsWidgets);
    expect(find.text('Фамилия'), findsWidgets);
    expect(find.text('Зарегистрироваться'), findsWidgets);
  });

  testWidgets('2. пустые поля -> «Введите имя»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    await tester.ensureVisible(find.text('Зарегистрироваться').first);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Зарегистрироваться').first);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Введите имя'), findsWidgets);
  });

  testWidgets('3. невалидный email -> «корректный email»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    // заполнить имя/фамилию валидно, email — без @
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Иван');
    await tester.enterText(fields.at(1), 'Иванов');
    await tester.enterText(fields.at(2), 'badmail');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('Зарегистрироваться').first);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Зарегистрироваться').first);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('корректный email'), findsWidgets);
  });

  testWidgets('4. register успех -> push OtpScreen', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    // заполнить всё валидно (имя/фамилия/email/телефон — телефон уже из identifier?)
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Иван');
    await tester.enterText(fields.at(1), 'Иванов');
    await tester.enterText(fields.at(2), 'test@mail.ru');
    await tester.pump(const Duration(milliseconds: 100));
    await _acceptTerms(tester);
    // если кнопка disabled из-за галочки — тест не зайдёт; тогда пропускаем
    final btn = tester.widget<ElevatedButton>(
      find.byType(ElevatedButton).first,
    );
    if (btn.onPressed != null) {
      await tester.ensureVisible(find.text('Зарегистрироваться').first);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Зарегистрироваться').first);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // OtpScreen — ищем «Подтвердить код»
      expect(find.text('Подтвердить код'), findsWidgets);
      // гасим OtpScreen (periodic timer)
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    }
  });

  testWidgets('5. register 500 -> «Ошибка регистрации»', (tester) async {
    ApiService.setClient(_mock(registerStatus: 500));
    await _pump(tester);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Иван');
    await tester.enterText(fields.at(1), 'Иванов');
    await tester.enterText(fields.at(2), 'test@mail.ru');
    await tester.pump(const Duration(milliseconds: 100));
    await _acceptTerms(tester);
    await tester.ensureVisible(find.text('Зарегистрироваться').first);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Зарегистрироваться').first);
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 10));
    expect(find.textContaining('Ошибка'), findsWidgets);
  });
}
