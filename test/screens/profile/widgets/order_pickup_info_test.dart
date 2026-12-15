import 'package:beauty_rosha/screens/profile/widgets/order_pickup_info.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('ПВЗ: провайдер, название, адрес', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        const OrderPickupInfo(
          order: {},
          data: {
            'provider': 'cdek',
            'point_name': 'ПВЗ CDEK',
            'point_address': 'Брянск, ул. Ленина, 1',
          },
        ),
      ),
    );

    expect(find.textContaining('CDEK'), findsWidgets);
    expect(find.text('ПВЗ CDEK'), findsOneWidget);
    expect(find.text('Брянск, ул. Ленина, 1'), findsOneWidget);
  });

  testWidgets('код выдачи (yandex_pickup_code) отображается', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        const OrderPickupInfo(
          order: {'yandex_pickup_code': 'ABC123'},
          data: {'provider': 'yandex', 'point_name': 'ПВЗ Яндекс'},
        ),
      ),
    );

    expect(find.textContaining('ABC123'), findsOneWidget);
  });

  testWidgets('срок хранения (expiration) отображается', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        const OrderPickupInfo(
          order: {
            'cdek_storage_expiration_date': '2026-12-05',
            'status': 'ready_pickup',
          },
          data: {'provider': 'cdek', 'point_name': 'ПВЗ CDEK'},
        ),
      ),
    );

    expect(find.text('Срок хранения до: 5 дек 2026'), findsOneWidget);
  });

  testWidgets('пустые данные: нет исключений', (tester) async {
    await tester.pumpWidget(
      pumpApp(const OrderPickupInfo(order: {}, data: {})),
    );

    expect(find.byType(OrderPickupInfo), findsOneWidget);
  });
}
