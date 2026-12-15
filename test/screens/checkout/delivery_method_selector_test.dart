import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/screens/checkout/widgets/delivery_method_selector.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('1. рендер «Способ доставки»', (tester) async {
    await tester.pumpWidget(pumpDelivery(const DeliveryMethodSelector()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Способ доставки'), findsOneWidget);
  });

  testWidgets('2. Брянск -> табы «Самовывоз»/«Курьером»', (tester) async {
    await tester.pumpWidget(pumpDelivery(const DeliveryMethodSelector()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Самовывоз'), findsWidgets);
    expect(find.text('Курьером'), findsWidgets);
  });

  testWidgets('3. Почеп -> «Из пункта выдачи», нет «Курьером»', (tester) async {
    final checkout = FakeCheckout()..setDeliveryMethod('pickup-point');
    await tester.pumpWidget(
      pumpDelivery(
        const DeliveryMethodSelector(city: 'Почеп'),
        checkout: checkout,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Из пункта выдачи'), findsWidgets);
    expect(find.text('Курьером'), findsNothing);
  });

  testWidgets('4. тап «Курьером» -> setDeliveryMethod courier', (tester) async {
    final checkout = FakeCheckout();
    await tester.pumpWidget(
      pumpDelivery(const DeliveryMethodSelector(), checkout: checkout),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Курьером').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(checkout.deliveryMethod, 'courier');
  });

  testWidgets('5. тап «Самовывоз» -> setDeliveryMethod pickup-store', (
    tester,
  ) async {
    final checkout = FakeCheckout();
    await tester.pumpWidget(
      pumpDelivery(const DeliveryMethodSelector(), checkout: checkout),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Самовывоз').first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(checkout.deliveryMethod, 'pickup-store');
  });

  testWidgets('6. Москва (не Брянск/область) -> только «Из пункта выдачи»', (
    tester,
  ) async {
    final checkout = FakeCheckout()..setDeliveryMethod('pickup-point');
    await tester.pumpWidget(
      pumpDelivery(
        const DeliveryMethodSelector(city: 'Москва'),
        checkout: checkout,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Из пункта выдачи'), findsWidgets);
    expect(find.text('Курьером'), findsNothing);
    expect(find.text('Самовывоз'), findsNothing);
  });

  testWidgets('7. Брянская область (Клинцы) -> самовывоз + ПВЗ, без курьера', (
    tester,
  ) async {
    final checkout = FakeCheckout()..setDeliveryMethod('pickup-point');
    await tester.pumpWidget(
      pumpDelivery(
        const DeliveryMethodSelector(city: 'Клинцы'),
        checkout: checkout,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Из пункта выдачи'), findsWidgets);
    expect(find.text('Курьером'), findsNothing);
  });
}
