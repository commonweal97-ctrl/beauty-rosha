import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/checkout/widgets/city_currency_header.dart';
import 'package:beauty_rosha/widgets/cart/free_delivery_progress_bar.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/fakes.dart';

Widget _wrap({
  required String city,
  required VoidCallback onTap,
  required CartProvider cart,
  required CityProvider cityProvider,
  required CurrencyProvider currency,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CartProvider>.value(value: cart),
      ChangeNotifierProvider<CityProvider>.value(value: cityProvider),
      ChangeNotifierProvider<CurrencyProvider>.value(value: currency),
    ],
    child: pumpApp(
      CityCurrencyHeader(city: city, onCityTap: onTap, cartTotal: 1000),
    ),
  );
}

void main() {
  testWidgets('город отображается', (tester) async {
    await tester.pumpWidget(
      _wrap(
        city: 'Москва',
        onTap: () {},
        cart: FakeCart(1000),
        cityProvider: FakeCity(ozonThreshold: 2000, otherThreshold: 5000),
        currency: FakeCurrency('RUB', 1.0),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Москва'), findsOneWidget);
  });

  testWidgets('длинный город (>18) -> обрезка с "..."', (tester) async {
    const long = 'Петропавловск-Камчатский-Очень-Длинный';
    await tester.pumpWidget(
      _wrap(
        city: long,
        onTap: () {},
        cart: FakeCart(1000),
        cityProvider: FakeCity(ozonThreshold: 2000),
        currency: FakeCurrency('RUB', 1.0),
      ),
    );
    await tester.pumpAndSettle();
    // substring(0,15) + '...'
    expect(find.text('${long.substring(0, 15)}...'), findsOneWidget);
  });

  testWidgets('тап -> onCityTap вызван', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        city: 'Москва',
        onTap: () => taps++,
        cart: FakeCart(1000),
        cityProvider: FakeCity(ozonThreshold: 2000),
        currency: FakeCurrency('RUB', 1.0),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Москва'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('deliveryInfo.providers -> логотипы (Image.asset)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        city: 'Москва',
        onTap: () {},
        cart: FakeCart(1000),
        cityProvider: FakeCity(ozonThreshold: 2000, otherThreshold: 5000)
          ..deliveryInfoOverride = DeliveryEstimate(
            title: '',
            subtitle: '',
            city: 'Москва',
            providers: const ['yandex', 'ozon'],
          ),
        currency: FakeCurrency('RUB', 1.0),
      ),
    );
    await tester.pumpAndSettle();
    // 2 логотипа в Wrap (внутри FreeDeliveryProgressBar тоже есть Image? — только если bar рендерится)
    expect(find.byType(Image), findsNWidgets(2));
  });

  testWidgets('без providers -> нет Wrap, но FreeDeliveryProgressBar есть', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        city: 'Москва',
        onTap: () {},
        cart: FakeCart(1000),
        cityProvider: FakeCity(ozonThreshold: 2000, otherThreshold: 5000),
        currency: FakeCurrency('RUB', 1.0),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FreeDeliveryProgressBar), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('progress bar: total < ozon -> текст "до Ozon"', (tester) async {
    await tester.pumpWidget(
      _wrap(
        city: 'Москва',
        onTap: () {},
        cart: FakeCart(500),
        cityProvider: FakeCity(ozonThreshold: 2000, otherThreshold: 5000),
        currency: FakeCurrency('RUB', 1.0),
      ),
    );
    await tester.pumpAndSettle();
    // 2000 - 500 = 1500 до Ozon (текст может быть Text.rich -> findRichText)
    expect(find.textContaining('1500', findRichText: true), findsOneWidget);
  });
}
