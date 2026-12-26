import 'package:beauty_rosha/widgets/sale_countdown_timer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

Widget _wrap(
  DateTime end, {
  DateTime? start,
  bool compact = false,
  DateTime Function()? now,
}) => pumpApp(
  SizedBox(
    width: 400,
    height: 200,
    child: SaleCountdownTimer(
      saleEndDate: end,
      saleStartDate: start,
      compact: compact,
      now: now,
    ),
  ),
);

void main() {
  testWidgets('full: «До конца акции» + время + прогресс', (tester) async {
    final end = DateTime.now().add(const Duration(days: 2, hours: 5));
    await tester.pumpWidget(_wrap(end));
    await tester.pump();

    expect(find.text('До конца акции'), findsOneWidget);
    // время в формате «1 дн 23:59:59» / «2 дн ...» — ищем «дн »
    expect(find.textContaining('дн '), findsOneWidget);
    expect(find.text('🔥'), findsOneWidget);
  });

  testWidgets('compact: 🔥 + время, без заголовка', (tester) async {
    final end = DateTime.now().add(const Duration(hours: 1));
    await tester.pumpWidget(_wrap(end, compact: true));
    await tester.pump();

    expect(find.text('До конца акции'), findsNothing);
    expect(find.text('🔥'), findsOneWidget);
    expect(find.textContaining(':'), findsOneWidget);
  });

  testWidgets('просроченная акция -> пусто (SizedBox.shrink)', (tester) async {
    final end = DateTime.now().subtract(const Duration(minutes: 1));
    await tester.pumpWidget(_wrap(end));
    await tester.pump();

    expect(find.text('До конца акции'), findsNothing);
    expect(find.text('🔥'), findsNothing);
  });

  testWidgets('таймер тикает: время уменьшается (now injection)', (
    tester,
  ) async {
    final base = DateTime(2026, 12, 26, 12);
    final end = base.add(const Duration(hours: 1));
    var elapsed = 0;
    await tester.pumpWidget(
      _wrap(end, now: () => base.add(Duration(seconds: elapsed))),
    );
    await tester.pump();

    final before = tester.widget<Text>(
      find
          .byWidgetPredicate((w) => w is Text && (w.data ?? '').contains(':'))
          .first,
    );
    elapsed = 2;
    await tester.pump(const Duration(seconds: 2));
    final after = tester.widget<Text>(
      find
          .byWidgetPredicate((w) => w is Text && (w.data ?? '').contains(':'))
          .first,
    );
    expect(before.data, isNot(equals(after.data)));
    expect(before.data, contains('01:00:'));
    expect(after.data, contains('00:59:'));
  });

  testWidgets('dispose отменяет таймер (нет pending timers)', (tester) async {
    final end = DateTime.now().add(const Duration(hours: 1));
    await tester.pumpWidget(_wrap(end));
    await tester.pump();

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));

    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('saleStartDate задаёт прогресс (не падает)', (tester) async {
    final start = DateTime.now().subtract(const Duration(days: 1));
    final end = DateTime.now().add(const Duration(days: 1));
    await tester.pumpWidget(_wrap(end, start: start));
    await tester.pump();

    expect(find.text('До конца акции'), findsOneWidget);
  });
}
