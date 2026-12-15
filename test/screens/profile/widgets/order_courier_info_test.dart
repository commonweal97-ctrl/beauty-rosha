import 'package:beauty_rosha/screens/profile/widgets/order_courier_info.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('адрес + дата доставки', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        const OrderCourierInfo(
          data: {
            'address': 'Брянск, ул. Ленина, 1',
            'apartment': '42',
            'floor': '3',
            'entrance': '2',
            'doorphone': '42',
            'delivery_date': '2026-12-05',
            'delivery_time': '10-14',
          },
        ),
      ),
    );

    expect(find.text('Курьерская доставка'), findsOneWidget);
    expect(find.text('Брянск, ул. Ленина, 1'), findsOneWidget);
    expect(find.textContaining('Доставим 5.12'), findsOneWidget);
    expect(find.textContaining('с 10 до 14'), findsOneWidget);
  });

  testWidgets('без даты: блок даты скрыт', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        const OrderCourierInfo(data: {'address': 'Брянск, ул. Ленина, 1'}),
      ),
    );

    expect(find.text('Курьерская доставка'), findsOneWidget);
    expect(find.textContaining('Доставим'), findsNothing);
  });

  testWidgets('без адреса: «Адрес не указан»', (tester) async {
    await tester.pumpWidget(pumpApp(const OrderCourierInfo(data: {})));

    expect(find.text('Адрес не указан'), findsOneWidget);
  });
}
