import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/screens/checkout/widgets/payment_methods_block.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../helpers/pump_app.dart';

Widget _wrap({
  required CheckoutProvider checkout,
  required CartProvider cart,
  required CurrencyProvider currency,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CheckoutProvider>.value(value: checkout),
      ChangeNotifierProvider<CartProvider>.value(value: cart),
      ChangeNotifierProvider<CurrencyProvider>.value(value: currency),
    ],
    child: pumpApp(const PaymentMethodsBlock()),
  );
}

CheckoutProvider _checkout({
  String deliveryMethod = 'pickup-store',
  double deliveryCost = 0,
  String paymentMethod = 'card',
  double bonusAmount = 0,
  double serverTotal = 1000,
  List<String>? methodsAvailable,
  Map<String, dynamic>? limits,
  Map<String, dynamic>? installments,
  String currency = 'RUB',
}) {
  final c = CheckoutProvider();
  c.setDeliveryMethod(deliveryMethod);
  c.setDeliveryCost(deliveryCost);
  c.setPaymentMethod(paymentMethod);
  c.setBonusAmount(bonusAmount);
  c.setFromInitiate({
    'total': serverTotal,
    'bonus_available': 1000,
    'bonus_max': 1000,
    'methods_available':
        methodsAvailable ?? (currency == 'RUB' ? null : ['invoice']),
    'limits': limits ?? {'podeli_max': 30000, 'split_max': 50000},
    'installments':
        installments ??
        {
          'amounts': [250.0, 250.0, 250.0, 250.0],
          'dates': ['2026-01-01', '2026-02-01', '2026-03-01', '2026-04-01'],
        },
  });
  return c;
}

void main() {
  setUp(() {
    ApiService.clearCache();
    ApiService.setClient(
      MockClient((req) async => http.Response('{"success":true}', 200)),
    );
  });
  tearDown(ApiService.resetClient);

  testWidgets('dark: иконки способов оплаты контрастны (не чёрные)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CheckoutProvider>.value(value: _checkout()),
          ChangeNotifierProvider<CartProvider>.value(value: FakeCart(1000)),
          ChangeNotifierProvider<CurrencyProvider>.value(
            value: FakeCurrency('RUB', 1),
          ),
        ],
        child: pumpApp(const PaymentMethodsBlock(), colors: AppColors.dark),
      ),
    );
    await tester.pumpAndSettle();

    final svgs = tester.widgetList<SvgPicture>(find.byType(SvgPicture));
    expect(svgs, isNotEmpty);
    for (final svg in svgs) {
      expect(
        svg.colorFilter,
        ColorFilter.mode(AppColors.dark.textPrimary, BlendMode.srcIn),
      );
    }
  });

  testWidgets('RUB: card всегда, cod при free delivery', (tester) async {
    await tester.pumpWidget(
      _wrap(
        checkout: _checkout(),
        cart: FakeCart(1000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Картой'), findsOneWidget);
    expect(
      find.text('При получении'),
      findsOneWidget,
    ); // free delivery + pickup-store
  });

  testWidgets('RUB: cod НЕТ при платной доставке', (tester) async {
    await tester.pumpWidget(
      _wrap(
        checkout: _checkout(deliveryCost: 300),
        cart: FakeCart(1000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Картой'), findsOneWidget);
    expect(find.text('При получении'), findsNothing);
  });

  testWidgets('RUB: Подели есть при total <= 30000, нет при > 30000', (
    tester,
  ) async {
    // 30000 — на границе, есть
    await tester.pumpWidget(
      _wrap(
        checkout: _checkout(),
        cart: FakeCart(30000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Подели'), findsOneWidget);

    // 30001 — нет
    await tester.pumpWidget(
      _wrap(
        checkout: _checkout(),
        cart: FakeCart(30001),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Подели'), findsNothing);
  });

  testWidgets('RUB: Сплит есть при total <= 50000, нет при > 50000', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        checkout: _checkout(),
        cart: FakeCart(50000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Сплит'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        checkout: _checkout(),
        cart: FakeCart(50001),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Сплит'), findsNothing);
  });

  testWidgets('BYN: только invoice, нет RUB-методов', (tester) async {
    await tester.pumpWidget(
      _wrap(
        checkout: _checkout(),
        cart: FakeCart(1000),
        currency: FakeCurrency('BYN', 3.2),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Оплата в BYN'), findsOneWidget);
    expect(find.text('Картой'), findsNothing);
    expect(find.text('Подели'), findsNothing);
    expect(find.text('Сплит'), findsNothing);
    expect(find.text('При получении'), findsNothing);
  });

  testWidgets('KZT: только invoice', (tester) async {
    await tester.pumpWidget(
      _wrap(
        checkout: _checkout(),
        cart: FakeCart(1000),
        currency: FakeCurrency('KZT', 5.5),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Оплата в KZT'), findsOneWidget);
    expect(find.text('Картой'), findsNothing);
  });

  testWidgets('Тап на Подели -> выбран, installments-блок (4 платежа)', (
    tester,
  ) async {
    final checkout = _checkout(
      installments: {
        'amounts': [2500.0, 2500.0, 2500.0, 2500.0],
        'dates': ['2026-01-01', '2026-02-01', '2026-03-01', '2026-04-01'],
      },
    );
    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(10000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Подели'));
    await tester.pumpAndSettle();

    expect(checkout.paymentMethod, 'podeli');
    expect(find.text('4 платежа'), findsOneWidget); // podeli, не Сплит
    // 4 платежа по 2500 (10000/4, remainder 0).
    // formatPrice -> Text.rich -> findRichText: true (plainText '2500 ₽').
    expect(find.text('2500 ₽', findRichText: true), findsNWidgets(4));
  });

  testWidgets('Тап на Сплит -> installments (от 2 до 6 платежей)', (
    tester,
  ) async {
    final checkout = _checkout();
    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(10000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Сплит'));
    await tester.pumpAndSettle();

    expect(checkout.paymentMethod, 'yandex_split');
    expect(find.text('от 2 до 6 платежей'), findsOneWidget);
  });

  testWidgets('Автовыбор: недоступный метод (podeli при 40000) -> card', (
    tester,
  ) async {
    final checkout = _checkout(
      paymentMethod: 'podeli', // недоступен: total 40000 > 30000
    );
    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(40000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    // post-frame callback должен выбрать первый доступный (cod при free delivery)
    expect(checkout.paymentMethod, isNot('podeli'));
  });

  testWidgets('server methods_available: только card+podeli (без Сплит)', (
    tester,
  ) async {
    final checkout = _checkout();
    checkout.setFromInitiate({
      'order_id': 1,
      'total': 40000,
      'methods_available': ['card', 'podeli'],
      'limits': {'podeli_max': 30000, 'split_max': 50000},
      'installments': {
        'amounts': [10000.0, 10000.0, 10000.0, 10000.0],
        'dates': ['2026-01-01', '2026-02-01', '2026-03-01', '2026-04-01'],
      },
    });

    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(40000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Картой'), findsOneWidget);
    expect(find.text('Подели'), findsOneWidget);
    expect(find.text('Сплит'), findsNothing);
  });
  testWidgets('methods_meta: podeli available=false -> не показан', (
    tester,
  ) async {
    final c = _checkout();
    c.setFromInitiate(<String, dynamic>{
      'total': 60000,
      'bonus_available': 1000,
      'bonus_max': 1000,
      'limits': {'podeli_max': 30000, 'split_max': 50000},
      'installments': {
        'amounts': [15000.0, 15000.0, 15000.0, 15000.0],
        'dates': ['2026-01-01', '2026-02-01', '2026-03-01', '2026-04-01'],
      },
      'methods_meta': [
        {'id': 'card', 'available': true, 'limit': null, 'reason': null},
        {'id': 'podeli', 'available': false, 'limit': 30000, 'reason': 'limit'},
        {
          'id': 'yandex_split',
          'available': false,
          'limit': 50000,
          'reason': 'limit',
        },
      ],
    });
    await tester.pumpWidget(
      _wrap(
        checkout: c,
        cart: FakeCart(60000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Картой'), findsOneWidget);
    expect(find.text('Подели'), findsNothing);
    expect(find.text('Сплит'), findsNothing);
  });

  testWidgets('methods_meta: podeli available=true -> показан', (tester) async {
    final c = _checkout();
    c.setFromInitiate(<String, dynamic>{
      'total': 20000,
      'bonus_available': 1000,
      'bonus_max': 1000,
      'limits': {'podeli_max': 30000, 'split_max': 50000},
      'installments': {
        'amounts': [5000.0, 5000.0, 5000.0, 5000.0],
        'dates': ['2026-01-01', '2026-02-01', '2026-03-01', '2026-04-01'],
      },
      'methods_meta': [
        {'id': 'card', 'available': true, 'limit': null, 'reason': null},
        {'id': 'podeli', 'available': true, 'limit': 30000, 'reason': null},
      ],
    });
    await tester.pumpWidget(
      _wrap(
        checkout: c,
        cart: FakeCart(20000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Картой'), findsOneWidget);
    expect(find.text('Подели'), findsOneWidget);
  });
}
