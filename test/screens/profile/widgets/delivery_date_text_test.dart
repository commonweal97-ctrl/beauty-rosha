import 'package:beauty_rosha/screens/profile/widgets/delivery_date_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('дата + интервал: «-» → «до»', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        const DeliveryDateText(
          deliveryDate: '2026-12-05',
          deliveryTime: '10-14',
        ),
      ),
    );

    expect(find.text('Доставим 5.12 с 10 до 14'), findsOneWidget);
  });

  testWidgets('без времени: только дата', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        const DeliveryDateText(deliveryDate: '2026-12-05', deliveryTime: ''),
      ),
    );

    expect(find.text('Доставим 5.12'), findsOneWidget);
  });

  testWidgets('невалидная дата → исходная строка (fallback)', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        const DeliveryDateText(deliveryDate: 'не дата', deliveryTime: ''),
      ),
    );

    expect(find.text('Доставим не дата'), findsOneWidget);
  });
}
