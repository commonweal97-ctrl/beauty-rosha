import 'package:beauty_rosha/screens/profile/widgets/order_store_info.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('серверные данные: name, address, work_hours, phone', (
    tester,
  ) async {
    String? calledPhone;
    await tester.pumpWidget(
      pumpApp(
        OrderStoreInfo(
          store: const {
            'name': 'Б•Роща — Брянск',
            'address': 'Брянск, проспект Станке Димитрова, 65',
            'phone': '+7 (920) 844-77-32',
            'work_hours': 'Будни: 10:00–19:00, Выходные: 10:00–18:00',
          },
          onCallPhone: (p) => calledPhone = p,
        ),
      ),
    );

    expect(find.text('Самовывоз из магазина'), findsOneWidget);
    expect(find.text('Б•Роща — Брянск'), findsOneWidget);
    expect(find.text('Брянск, проспект Станке Димитрова, 65'), findsOneWidget);
    expect(
      find.text('Будни: 10:00–19:00, Выходные: 10:00–18:00'),
      findsOneWidget,
    );
    expect(find.text('+7 (920) 844-77-32'), findsOneWidget);

    await tester.tap(find.text('+7 (920) 844-77-32'));
    expect(calledPhone, '+7 (920) 844-77-32');
  });

  testWidgets('пустой store: строки скрыты, нет исключений', (tester) async {
    await tester.pumpWidget(pumpApp(OrderStoreInfo(onCallPhone: (_) {})));

    expect(find.text('Самовывоз из магазина'), findsOneWidget);
    expect(find.text('График'), findsNothing);
    expect(find.text('Телефон'), findsNothing);
  });

  testWidgets('старый формат: store_name без phone/work_hours', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        OrderStoreInfo(
          store: const {'store_name': 'Б•Роща — Брянск'},
          onCallPhone: (_) {},
        ),
      ),
    );

    expect(find.text('Б•Роща — Брянск'), findsOneWidget);
    expect(find.text('Телефон'), findsNothing);
    expect(find.text('График'), findsNothing);
  });

  testWidgets('name приоритетнее store_name', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        OrderStoreInfo(
          store: const {'name': 'Новое имя', 'store_name': 'Старое'},
          onCallPhone: (_) {},
        ),
      ),
    );

    expect(find.text('Новое имя'), findsOneWidget);
    expect(find.text('Старое'), findsNothing);
  });
}
