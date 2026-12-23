import 'package:beauty_rosha/widgets/order/delivery_progress_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

Widget _wrap(DeliveryProgressBar w) => pumpApp(
  Scaffold(
    body: SingleChildScrollView(child: SizedBox(width: 600, child: w)),
  ),
);

DeliveryProgressBar _bar({
  String status = 'processing',
  String method = 'courier',
  String createdAt = '2025-10-31 16:41:00',
  String? shippingAt,
  String? waitingAt,
  String? completedAt,
  String? estimated,
  String? deliveryTime,
  String? pointAddress,
}) => DeliveryProgressBar(
  status: status,
  deliveryMethod: method,
  createdAt: createdAt,
  shippingAt: shippingAt,
  waitingAt: waitingAt,
  completedAt: completedAt,
  estimatedDeliveryDate: estimated,
  deliveryTime: deliveryTime,
  pointAddress: pointAddress,
);

void main() {
  testWidgets('courier -> 4 шага (Курьер в пути)', (tester) async {
    await tester.pumpWidget(_wrap(_bar()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Создан'), findsOneWidget);
    expect(find.text('Обработка'), findsOneWidget);
    expect(find.text('Курьер в пути'), findsOneWidget);
    expect(find.text('Получен'), findsOneWidget);
  });

  testWidgets('pickup-store -> 4 шага (Готов к выдаче)', (tester) async {
    await tester.pumpWidget(_wrap(_bar(method: 'pickup-store')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Готов к выдаче'), findsOneWidget);
    expect(find.text('Курьер в пути'), findsNothing);
  });

  testWidgets('default (ПВЗ) -> 5 шагов (В пути, В ПВЗ)', (tester) async {
    await tester.pumpWidget(_wrap(_bar(method: 'pickup')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('В пути'), findsOneWidget);
    expect(find.text('В ПВЗ'), findsOneWidget);
  });

  testWidgets('completed -> estimated НЕ показывается', (tester) async {
    await tester.pumpWidget(
      _wrap(_bar(status: 'completed', estimated: '2025-11-05')),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Ожидаемая доставка'), findsNothing);
  });

  testWidgets(
    'processing + estimated -> «Ожидаемая доставка: ...» + shortDate',
    (tester) async {
      await tester.pumpWidget(_wrap(_bar(estimated: '2025-11-05')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.textContaining('Ожидаемая доставка: 2025-11-05'),
        findsOneWidget,
      );
      // createdAt '2025-10-31 16:41:00' -> «31 окт»
      expect(find.text('31 окт'), findsOneWidget);
    },
  );

  testWidgets('courier + deliveryTime -> «Доставим с 10:00 до 12:00»', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(_bar(deliveryTime: '10:00-12:00')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Доставим с 10:00 до 12:00'), findsOneWidget);
  });
}
