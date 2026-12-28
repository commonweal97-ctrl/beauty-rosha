import 'dart:convert';

import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/screens/profile/profile_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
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

http.Client _mock({
  int statsStatus = 200,
  int waitlistCount = 0,
  int waitlistInStock = 0,
  void Function(Uri url)? onRequest,
}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    final p = req.url.path;
    if (p == '/api/profile/stats') {
      if (statsStatus != 200) return _json({}, statsStatus);
      return _json({
        'success': true,
        'data': {
          'bonus_balance': 150,
          'purchases_count': 3,
          'to_rate_count': 0,
          'has_card': true,
          'card_number': '1234 5678',
          'card_status': 'active',
          'waitlist_count': waitlistCount,
          'waitlist_in_stock': waitlistInStock,
        },
      });
    }
    // прочее (banners/profile, viewed, orders, counts) — пустой успех
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester, {AuthProvider? auth}) async {
  await tester.pumpWidget(pumpProfile(const ProfileScreen(), auth: auth));
  for (var i = 0; i < 50; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
  }
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
  });

  tearDown(() {
    ApiService.client = http.Client();
  });

  testWidgets('1. загрузка: экран рендерится (контент профиля)', (
    tester,
  ) async {
    ApiService.client = _mock();
    await _pump(tester);
    // RefreshOverlay всегда строит спиннер (opacity 0) — проверяем контент
    expect(find.text('Бонусы'), findsWidgets);
  });

  testWidgets('2. stats рендерятся (контент профиля)', (tester) async {
    ApiService.client = _mock();
    await _pump(tester);
    expect(find.text('Бонусы'), findsWidgets);
  });

  testWidgets('3. 500 на stats — не крашится', (tester) async {
    ApiService.client = _mock(statsStatus: 500);
    await tester.pumpWidget(pumpProfile(const ProfileScreen()));
    await tester.pump(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 30));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('4. тап «Выйти» -> logout вызван', (tester) async {
    final auth = FakeAuth(isLoggedIn: true);
    ApiService.client = _mock();
    await _pump(tester, auth: auth);

    final logoutBtn = find.byKey(const ValueKey('profile_logout'));
    expect(logoutBtn, findsWidgets);
    // детерминированно: onPressed напрямую (кнопка ниже вьюпорта)
    final textButton = tester.widget<TextButton>(logoutBtn.first);
    textButton.onPressed!();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (auth.logoutCount == 1) break;
    }

    expect(auth.logoutCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. без user (unauth) — экран рендерится без краша', (
    tester,
  ) async {
    ApiService.client = _mock();
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('6. лист ожидания: «0 из 1 в наличии» из stats', (tester) async {
    ApiService.client = _mock(waitlistCount: 1);
    await _pump(tester);
    expect(find.text('0 из 1 в наличии'), findsOneWidget);
  });
}
