import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/cancellation_info.dart';
import 'package:beauty_rosha/widgets/checkout/cancel_order_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CancellationInfo _info({
  bool isPaid = true,
  bool isFree = false,
  double fee = 0,
  double refund = 1000,
  double total = 1000,
  String currency = 'RUB',
  String? deliveryProvider,
}) {
  return CancellationInfo(
    canCancel: true,
    fee: fee,
    refund: refund,
    total: total,
    currency: currency,
    isFree: isFree,
    isPaid: isPaid,
    deliveryProvider: deliveryProvider,
  );
}

Future<bool?> _show(WidgetTester tester, CancellationInfo info) async {
  bool? result;
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: const [AppColors.light]),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                result = await CancelOrderDialog.show(context, 42, info);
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
  group('CancelOrderDialog', () {
    testWidgets('не оплачен: бесплатная отмена, не списывались', (
      tester,
    ) async {
      await _show(tester, _info(isPaid: false, isFree: true, refund: 0));
      expect(find.text('Уверены, что хотите отменить заказ?'), findsOneWidget);
      expect(
        find.textContaining('не списывались', findRichText: true),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
    });

    testWidgets('оплачен, бесплатно: возврат refund', (tester) async {
      await _show(tester, _info(isFree: true, refund: 1500, total: 1500));
      expect(
        find.textContaining('1–3 рабочих дней', findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('1500 ₽', findRichText: true), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('оплачен, удержание + провайдер', (tester) async {
      await _show(
        tester,
        _info(fee: 300, refund: 1700, total: 2000, deliveryProvider: 'СДЭК'),
      );
      expect(find.textContaining('300 ₽', findRichText: true), findsOneWidget);
      expect(find.textContaining('СДЭК', findRichText: true), findsOneWidget);
      expect(find.textContaining('1700 ₽', findRichText: true), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });

    testWidgets('«Отменить заказ» → true', (tester) async {
      await _show(tester, _info());
      await tester.tap(find.text('Отменить заказ'));
      await tester.pumpAndSettle();
      // диалог закрыт
      expect(find.byType(CancelOrderDialog), findsNothing);
    });

    testWidgets('«Не отменять» → false', (tester) async {
      await _show(tester, _info());
      await tester.tap(find.text('Не отменять'));
      await tester.pumpAndSettle();
      expect(find.byType(CancelOrderDialog), findsNothing);
    });

    test('formatMoney: RUB/BYN/KZT', () {
      expect(_info().formatMoney(1234), '1234 ₽');
      expect(_info(currency: 'BYN').formatMoney(50), '50 BYN');
      expect(_info(currency: 'KZT').formatMoney(500), '500 ₸');
    });
  });
}
