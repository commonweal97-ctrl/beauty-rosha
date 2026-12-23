import 'dart:convert';

import 'package:beauty_rosha/screens/auth/email_input_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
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

http.Client _mock({int status = 200, void Function(Uri)? onRequest}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    if (req.url.path.contains('/api/auth/send-otp')) {
      if (status != 200) return _json({}, status);
      return _json({
        'success': true,
        'data': {'ok': true},
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    pumpEmail(const EmailInputScreen(userId: 1, phone: '+79001234567')),
  );
  await tester.pump(const Duration(milliseconds: 100));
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

  testWidgets('1. рендер: «Укажите email» + кнопка', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.textContaining('Укажите email'), findsWidgets);
    expect(find.text('Продолжить'), findsOneWidget);
  });

  testWidgets('2. пустой email -> кнопка disabled', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    final btn = tester.widget<ElevatedButton>(
      find.byType(ElevatedButton).first,
    );
    expect(btn.onPressed, isNull);
  });

  testWidgets('3. валидный email -> кнопка active', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    await tester.enterText(find.byType(TextField).first, 'test@mail.ru');
    await tester.pump(const Duration(milliseconds: 100));
    final btn = tester.widget<ElevatedButton>(
      find.byType(ElevatedButton).first,
    );
    expect(btn.onPressed, isNotNull);
  });

  testWidgets('4. sendOtp вызван -> запрос', (tester) async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/auth/send-otp')) calls++;
        return _json({
          'success': true,
          'data': {'ok': true},
        });
      }),
    );
    await _pump(tester);
    await tester.enterText(find.byType(TextField).first, 'test@mail.ru');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('Продолжить').first);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Продолжить').first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(calls, greaterThanOrEqualTo(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('5. 500 -> не крашится', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await _pump(tester);
    await tester.enterText(find.byType(TextField).first, 'test@mail.ru');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('Продолжить').first);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Продолжить').first);
    await tester.pump(const Duration(seconds: 10));
    expect(tester.takeException(), isNull);
  });
}
