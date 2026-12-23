import 'package:beauty_rosha/models/cancellation_info.dart';
import 'package:beauty_rosha/widgets/checkout/cancel_order_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

CancellationInfo _info({
  bool isPaid = false,
  bool isFree = true,
  double fee = 0,
  double refund = 0,
  double total = 1000,
  String? provider,
}) => CancellationInfo(
  canCancel: true,
  fee: fee,
  refund: refund,
  total: total,
  currency: 'RUB',
  isFree: isFree,
  isPaid: isPaid,
  deliveryProvider: provider,
);

Future<bool?> _show(WidgetTester tester, CancellationInfo info) async {
  bool? result;
  await tester.pumpWidget(
    pumpApp(
      Builder(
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
  testWidgets('1. !isPaid -> бесплатная, не списывались', (tester) async {
    await _show(tester, _info());
    expect(find.textContaining('бесплатная', findRichText: true), findsWidgets);
    expect(
      find.textContaining('не списывались', findRichText: true),
      findsWidgets,
    );
  });

  testWidgets('2. isPaid && isFree -> вернутся + refund', (tester) async {
    await _show(tester, _info(isPaid: true, refund: 1000));
    expect(find.textContaining('вернутся', findRichText: true), findsWidgets);
    expect(find.textContaining('1000', findRichText: true), findsWidgets);
  });

  testWidgets('3. isPaid && !isFree -> удержано + provider + refund', (
    tester,
  ) async {
    await _show(
      tester,
      _info(
        isPaid: true,
        isFree: false,
        fee: 200,
        refund: 800,
        provider: 'cdek',
      ),
    );
    expect(
      find.textContaining('Будет удержано', findRichText: true),
      findsWidgets,
    );
    expect(find.textContaining('cdek', findRichText: true), findsWidgets);
    expect(find.textContaining('800', findRichText: true), findsWidgets);
  });

  testWidgets('4. «Отменить заказ» -> true', (tester) async {
    bool? result;
    await tester.pumpWidget(
      pumpApp(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await CancelOrderDialog.show(
                    context,
                    42,
                    _info(isPaid: true, refund: 1000),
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
    await tester.tap(find.text('Отменить заказ'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('5. «Не отменять» -> false', (tester) async {
    bool? result;
    await tester.pumpWidget(
      pumpApp(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await CancelOrderDialog.show(
                    context,
                    42,
                    _info(isPaid: true, refund: 1000),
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
    await tester.tap(find.text('Не отменять'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
}
