import 'dart:convert';

import 'package:beauty_rosha/core/bonus_rate.dart';
import 'package:beauty_rosha/screens/checkout/widgets/bonus_block.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({int maxSpendRub = 100}) {
  return MockClient((req) async {
    if (req.url.path == '/api/bonus/check') {
      return _json({
        'success': true,
        'data': {'max_spend_rub': maxSpendRub, 'max_spend': maxSpendRub},
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(
  WidgetTester tester, {
  FakeAuth? auth,
  FakeCart? cart,
  FakeCheckout? co,
  FakeBonus? bonus,
  Widget? child,
}) async {
  await tester.pumpWidget(
    pumpBonus(
      child ?? const BonusBlock(),
      auth: auth,
      cart: cart,
      checkout: co,
      bonus: bonus,
    ),
  );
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
    await _pump(tester, auth: FakeAuth());
    expect(find.textContaining('Списать бонусы'), findsNothing);
  });

  testWidgets('2. залогинен + баланс -> «Списать бонусы»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester, bonus: FakeBonus(balanceValue: 150));
    expect(find.textContaining('Списать бонусы'), findsWidgets);
  });

  testWidgets('3. toggle Switch -> setBonusAmount', (tester) async {
    ApiService.setClient(_mock());
    final co = FakeCheckout();
    await _pump(tester, co: co, bonus: FakeBonus(balanceValue: 150));
    final sw = find.byType(Switch);
    expect(sw, findsWidgets);
    await tester.tap(sw.first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(co.bonusAmounts, isNotEmpty);
  });

  testWidgets('4. balance 0 -> не крашится (нет блока)', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester, bonus: FakeBonus());
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Списать бонусы'), findsNothing);
  });

  testWidgets('5. лимит bonus/check -> toggle ставит max', (tester) async {
    ApiService.setClient(_mock());
    final co = FakeCheckout();
    await _pump(tester, co: co, bonus: FakeBonus(balanceValue: 150));
    await tester.tap(find.byType(Switch).first);
    await tester.pump(const Duration(milliseconds: 200));
    // bonusAmount = maxBonusRub (100) — не больше 150
    expect(co.bonusAmounts.last, lessThanOrEqualTo(150));
  });
  testWidgets('6. clamp к balance: max 9999, balance 300 -> «не более 300»', (
    tester,
  ) async {
    ApiService.setClient(_mock(maxSpendRub: 9999));
    final co = FakeCheckout();
    await _pump(tester, co: co, bonus: FakeBonus(balanceValue: 300));
    // toggle -> setBonusAmount(300) (clamp к балансу, не 9999)
    await tester.tap(find.byType(Switch).first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(co.bonusAmounts.last, 300);
  });

  testWidgets('7. bonus/check failure (500) -> не крашится', (tester) async {
    ApiService.setClient(
      MockClient((req) async => _json({'success': false}, 500)),
    );
    await _pump(tester, bonus: FakeBonus(balanceValue: 150));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '9. bonusMax из провайдера (RUB) -> HTTP /api/bonus/check НЕ вызывается',
    (tester) async {
      var checkCount = 0;
      ApiService.setClient(
        MockClient((req) async {
          if (req.url.path == '/api/bonus/check') {
            checkCount++;
            return _json({
              'success': true,
              'data': {'max_spend_rub': 100, 'max_spend': 100},
            });
          }
          return _json({'success': true, 'data': <String, dynamic>{}});
        }),
      );
      final co = FakeCheckout()..bonusMaxValue = 500;
      await _pump(tester, co: co, bonus: FakeBonus(balanceValue: 1000));
      expect(checkCount, 0);
    },
  );
  testWidgets('10. bonusMax=500 (RUB) -> toggle ставит 500, а не 100', (
    tester,
  ) async {
    ApiService.setClient(_mock());
    final co = FakeCheckout()..bonusMaxValue = 500;
    await _pump(tester, co: co, bonus: FakeBonus(balanceValue: 1000));
    await tester.tap(find.byType(Switch).first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(co.bonusAmounts.last, 500);
  });
  testWidgets('8. toggle off -> setBonusAmount(0)', (tester) async {
    ApiService.setClient(_mock());
    final co = FakeCheckout();
    await _pump(tester, co: co, bonus: FakeBonus(balanceValue: 150));
    final sw = find.byType(Switch).first;
    // on
    await tester.tap(sw);
    await tester.pump(const Duration(milliseconds: 200));
    expect(co.bonusAmounts.last, greaterThan(0));
    // off
    await tester.tap(sw);
    await tester.pump(const Duration(milliseconds: 200));
    expect(co.bonusAmounts.last, 0);
  });
  testWidgets('6b. _editBonus диалог -> «не более 300» (clamp к балансу)', (
    tester,
  ) async {
    ApiService.setClient(_mock(maxSpendRub: 9999));
    final co = FakeCheckout();
    await _pump(
      tester,
      co: co,
      bonus: FakeBonus(
        balanceValue: 300,
        bonusRateValue: BonusRate.fromJson(<String, dynamic>{
          'amount': 1,
          'currency': 'RUB',
          'decimals': 0,
          'symbol': '₽',
          'formatted': '1 ₽',
          'label': '1 бонус = 1 ₽',
        }),
      ),
    );
    // toggle on -> _bonusToSpend=300
    await tester.tap(find.byType(Switch).first);
    await tester.pump(const Duration(milliseconds: 200));
    // тап на «Списать бонусы · 300 бонусов» -> _editBonus (bottom sheet)
    await tester.tap(find.textContaining('бонусов').first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    // в диалоге «не более 300» (clamp)
    expect(find.textContaining('не более 300'), findsWidgets);
  });

  testWidgets('6c. bonusRate == null -> «не более 300» скрыто (SSOT)', (
    tester,
  ) async {
    ApiService.setClient(_mock(maxSpendRub: 9999));
    final co = FakeCheckout();
    await _pump(tester, co: co, bonus: FakeBonus(balanceValue: 300));
    await tester.tap(find.byType(Switch).first);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.textContaining('бонусов').first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('не более 300'), findsNothing);
  });

  testWidgets('11. recalcWithBonus использует selectedIds-снапшот', (
    tester,
  ) async {
    ApiService.setClient(_mock());
    final co = _RecordingCheckout();
    final cart = FakeCart(1000, checked: [1, 2], items: {1: 2, 2: 1});
    await _pump(
      tester,
      co: co,
      cart: cart,
      bonus: FakeBonus(balanceValue: 150),
      child: const BonusBlock(selectedIds: [1]),
    );
    await tester.tap(find.byType(Switch).first);
    await tester.pump(const Duration(milliseconds: 200));

    expect(co.recalcProductIds, [
      [1],
    ]);
    expect(co.recalcItems?.map((e) => e['product_id']), [1]);
  });
}

class _RecordingCheckout extends FakeCheckout {
  final List<List<int>?> recalcProductIds = [];
  List<Map<String, dynamic>>? recalcItems;

  @override
  Future<void> recalcWithBonus({
    List<int>? productIds,
    List<Map<String, dynamic>>? items,
  }) async {
    recalcProductIds.add(productIds);
    recalcItems = items;
  }
}
