import 'package:beauty_rosha/screens/profile/widgets/order_payment_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

OrderPaymentSheet _sheet({
  double total = 1000,
  bool isAwaitingPayment = true,
  double deliveryCost = 0,
  String deliveryMethod = 'pickup-store',
  VoidCallback? onCard,
  VoidCallback? onCod,
  VoidCallback? onPodeli,
  VoidCallback? onSplit,
}) {
  return OrderPaymentSheet(
    total: total,
    isAwaitingPayment: isAwaitingPayment,
    deliveryCost: deliveryCost,
    deliveryMethod: deliveryMethod,
    onCard: onCard ?? () {},
    onCod: onCod ?? () {},
    onPodeli: onPodeli ?? () {},
    onSplit: onSplit ?? () {},
    limits: const {'podeli_max': 30000, 'split_max': 50000},
  );
}

void main() {
  testWidgets('RUB 1000: card + cod (awaiting, free) + podeli + split', (
    tester,
  ) async {
    await tester.pumpWidget(pumpApp(_sheet()));

    expect(find.text('Картой онлайн'), findsOneWidget);
    expect(find.text('При получении'), findsOneWidget);
    expect(find.text('Подели'), findsOneWidget);
    expect(find.text('Сплит'), findsOneWidget);
  });

  testWidgets('cod скрыт при платной доставке', (tester) async {
    await tester.pumpWidget(pumpApp(_sheet(deliveryCost: 300)));

    expect(find.text('При получении'), findsNothing);
  });

  testWidgets('cod скрыт, если не awaiting_payment', (tester) async {
    await tester.pumpWidget(pumpApp(_sheet(isAwaitingPayment: false)));

    expect(find.text('При получении'), findsNothing);
  });

  testWidgets('podeli скрыт при total > 30000', (tester) async {
    await tester.pumpWidget(pumpApp(_sheet(total: 40000)));

    expect(find.text('Подели'), findsNothing);
    expect(find.text('Сплит'), findsOneWidget);
  });

  testWidgets('split скрыт при total > 50000', (tester) async {
    await tester.pumpWidget(pumpApp(_sheet(total: 60000)));

    expect(find.text('Сплит'), findsNothing);
  });

  testWidgets('тап по опции вызывает колбэк', (tester) async {
    var card = false;
    var cod = false;
    await tester.pumpWidget(
      pumpApp(_sheet(onCard: () => card = true, onCod: () => cod = true)),
    );

    await tester.tap(find.text('Картой онлайн'));
    expect(card, isTrue);

    await tester.tap(find.text('При получении'));
    expect(cod, isTrue);
  });
}
