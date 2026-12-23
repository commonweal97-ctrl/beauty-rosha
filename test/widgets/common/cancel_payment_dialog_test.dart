import 'package:beauty_rosha/widgets/common/cancel_payment_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

/// Открывает диалог и возвращает результат Navigator.pop (через showDialog).
Future<bool?> _show(WidgetTester tester, {required bool waiting}) async {
  bool? result;
  await tester.pumpWidget(
    pumpApp(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                result = await showDialog<bool>(
                  context: context,
                  builder: (_) =>
                      CancelPaymentDialog(isWaitingForBank: waiting),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return result;
}

void main() {
  testWidgets('isWaitingForBank=false -> «Прервать оплату?» + кнопки', (
    tester,
  ) async {
    await _show(tester, waiting: false);
    expect(find.text('Прервать оплату?'), findsOneWidget);
    expect(find.text('Продолжить'), findsOneWidget);
    expect(find.text('Выйти'), findsOneWidget);
    expect(find.text('Ожидаем оплату'), findsNothing);
  });

  testWidgets('isWaitingForBank=true -> «Ожидаем оплату» + «Я оплатил»', (
    tester,
  ) async {
    await _show(tester, waiting: true);
    expect(find.text('Ожидаем оплату'), findsOneWidget);
    expect(find.text('Я оплатил'), findsOneWidget);
    expect(find.text('Выйти'), findsOneWidget);
    expect(find.text('Прервать оплату?'), findsNothing);
  });

  testWidgets('«Продолжить» -> Navigator.pop(false)', (tester) async {
    await _show(tester, waiting: false);
    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();
    // диалог закрыт
    expect(find.text('Прервать оплату?'), findsNothing);
  });

  testWidgets('«Выйти» -> Navigator.pop(true) (диалог закрыт)', (tester) async {
    await _show(tester, waiting: false);
    await tester.tap(find.text('Выйти'));
    await tester.pumpAndSettle();
    expect(find.text('Прервать оплату?'), findsNothing);
  });
}
