
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/screens/checkout/widgets/bonus_block.dart';
import 'package:beauty_rosha/services/api_service.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({
  int points = 150,
  int balanceStatus = 200,
  int maxSpendRub = 100,
}) {
  return MockClient((req) async {
    final p = req.url.path;
    if (p == '/api/bonus/balance') {
      if (balanceStatus != 200) return _json({}, balanceStatus);
      return _json({
        'success': true,
        'data': {'points': points, 'bonus_rate': <String, dynamic>{}},
      });
    }
    if (p == '/api/bonus/check') {
      return _json({
        'success': true,
        'data': {'max_spend_rub': maxSpendRub, 'max_spend': maxSpendRub},
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester, {FakeAuth? auth, FakeCheckout? co}) async {
  await tester.pumpWidget(pumpBonus(
    const BonusBlock(),
    auth: auth,
    checkout: co,
  ));
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
  });

  tearDown(() {
    ApiService.setClient(http.Client());
  });

  testWidgets('1. не залогинен -> нет «Списать бонусы»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester, auth: FakeAuth(isLoggedIn: false));
    expect(find.textContaining('Списать бонусы'), findsNothing);
  });

  testWidgets('2. залогинен + баланс -> «Списать бонусы»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.textContaining('Списать бонусы'), findsWidgets);
  });

  testWidgets('3. toggle Switch -> setBonusAmount', (tester) async {
    ApiService.setClient(_mock());
    final co = FakeCheckout();
    await _pump(tester, co: co);
    final sw = find.byType(Switch);
    expect(sw, findsWidgets);
    await tester.tap(sw.first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(co.bonusAmounts, isNotEmpty);
  });

  testWidgets('4. balance 500 -> не крашится', (tester) async {
    ApiService.setClient(_mock(balanceStatus: 500));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. лимит bonus/check -> toggle ставит max', (tester) async {
    ApiService.setClient(_mock());
    final co = FakeCheckout();
    await _pump(tester, co: co);
    await tester.tap(find.byType(Switch).first);
    await tester.pump(const Duration(milliseconds: 200));
    // bonusAmount = maxBonusRub (100) — не больше 150
    expect(co.bonusAmounts.last, lessThanOrEqualTo(150));
  });
}
