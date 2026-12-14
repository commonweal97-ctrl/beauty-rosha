import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/widgets/bonus_history_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

Widget _wrap(FakeBonus bonus) => MultiProvider(
  providers: [ChangeNotifierProvider<BonusProvider>.value(value: bonus)],
  child: pumpApp(const Scaffold(body: BonusHistoryPopup())),
);

void main() {
  testWidgets('isHistoryLoading=true -> CircularProgressIndicator', (
    tester,
  ) async {
    final bonus = FakeBonus(isHistoryLoadingValue: true);
    await tester.pumpWidget(_wrap(bonus));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('пусто -> «Пока нет операций»', (tester) async {
    final bonus = FakeBonus();
    await tester.pumpWidget(_wrap(bonus));
    await tester.pump();
    expect(find.text('Пока нет операций'), findsOneWidget);
  });

  testWidgets('history: +100 «Покупка» заказ #5, -50 «Списание»', (
    tester,
  ) async {
    final bonus = FakeBonus(
      historyValue: [
        {
          'amount': 100,
          'reason': 'Покупка',
          'created_at': '2025-12-01T10:00:00',
          'order_id': '5',
        },
        {
          'amount': -50,
          'reason': 'Списание',
          'created_at': '2025-12-02T10:00:00',
        },
      ],
      totalHistoryValue: 2,
    );
    await tester.pumpWidget(_wrap(bonus));
    await tester.pump();

    expect(find.text('Покупка'), findsOneWidget);
    expect(find.text('Списание'), findsOneWidget);
    expect(find.text('+100'), findsOneWidget);
    expect(find.text('-50'), findsOneWidget);
    expect(find.text('Заказ #5'), findsOneWidget);
    // totalHistory > 0 -> «2 операции»
    expect(find.textContaining('операции'), findsOneWidget);
  });

  testWidgets('expiring: «Сгорят скоро», 200 бонусов, «Сгорят завтра»', (
    tester,
  ) async {
    final bonus = FakeBonus(
      expiringBatchesValue: [
        {'amount': 200, 'days_left': 1, 'expires_at': '2025-12-20'},
      ],
    );
    await tester.pumpWidget(_wrap(bonus));
    await tester.pump();

    expect(find.text('Сгорят скоро'), findsOneWidget);
    expect(find.text('200 бонусов'), findsOneWidget);
    expect(find.text('Сгорят завтра'), findsOneWidget);
  });

  testWidgets('initState -> loadHistory + loadExpiringBatches вызваны', (
    tester,
  ) async {
    final bonus = FakeBonus();
    await tester.pumpWidget(_wrap(bonus));
    await tester.pump();
    expect(bonus.loadHistoryCalls, 1);
    expect(bonus.loadExpiringCalls, 1);
  });
}
