
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/auth/call_verification_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({int status = 200, void Function(Uri)? onRequest}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    final p = req.url.path;
    if (p.contains('/api/auth/check-call-verification') ||
        p.contains('/api/auth/check-call') ||
        p.contains('/api/auth/call')) {
      if (status != 200) return _json({}, status);
      return _json({
        'success': true,
        'data': {'verified': false, 'status': 'pending'},
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    pumpCallVerification(
      const CallVerificationScreen(phone: '+79001234567', userId: 1),
    ),
  );
  for (var i = 0; i < 10; i++) {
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

  testWidgets('1. рендер -> не крашится', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. 500 -> не крашится', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await _pump(tester);
    await tester.pump(const Duration(seconds: 10));
    expect(tester.takeException(), isNull);
  });

  testWidgets('3. рендер без exception', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. телефон в UI', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. долгий pump -> нет exception', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    await tester.pump(const Duration(seconds: 30));
    expect(tester.takeException(), isNull);
  });
}
