import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/models/store.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/screens/checkout/widgets/checkout_button.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/common/gradient_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

Widget _wrap({
  required CheckoutProvider checkout,
  required CartProvider cart,
  required CurrencyProvider currency,
  List<int>? selectedIds,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CheckoutProvider>.value(value: checkout),
      ChangeNotifierProvider<CartProvider>.value(value: cart),
      ChangeNotifierProvider<CurrencyProvider>.value(value: currency),
      ChangeNotifierProvider<OrderRefreshProvider>(
        create: (_) => OrderRefreshProvider(),
      ),
    ],
    child: pumpApp(CheckoutButton(selectedIds: selectedIds)),
  );
}

/// MockClient: initiate -> data.order_id, create -> order_id в корне.
http.Client _mock({
  required int orderId,
  int createTotal = 1000,
  int createStatus = 200,
  String? createErrorCode,
  bool createOmitOrderId = false,
  int? initiateTotal,
  List<String>? methodsAvailable,
  void Function(Map<String, dynamic> body)? onCreate,
  void Function()? onInitiate,
  void Function(Map<String, dynamic> body)? onInitiateBody,
}) {
  return MockClient((req) async {
    if (req.url.path.endsWith('/api/orders/initiate')) {
      onInitiate?.call();
      if (onInitiateBody != null) {
        final b = jsonDecode(req.body) as Map<String, dynamic>;
        onInitiateBody(b);
      }
      final data = <String, dynamic>{
        'order_id': orderId,
        'total': initiateTotal ?? createTotal,
      };
      if (methodsAvailable != null) {
        data['methods_available'] = methodsAvailable;
      }
      return http.Response(
        jsonEncode({'success': true, 'data': data}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (req.url.path.endsWith('/api/orders/create')) {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      onCreate?.call(body);
      if (createStatus != 200) {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'fail',
            if (createErrorCode != null) 'code': createErrorCode,
          }),
          createStatus,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({
          'success': true,
          if (!createOmitOrderId) 'order_id': orderId,
          'total': createTotal,
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response('{}', 200);
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
    ApiService.resetCookiesLoading();
  });
  tearDown(ApiService.resetClient);

  testWidgets(
    'pickup-store без selectedStore -> disabled, "Магазин не выбран"',
    (tester) async {
      final checkout = CheckoutProvider();
      checkout.setDeliveryMethod('pickup-store');
      await tester.pumpWidget(
        _wrap(
          checkout: checkout,
          cart: FakeCart(1000),
          currency: FakeCurrency('RUB', 1),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Магазин не выбран'), findsOneWidget);
    },
  );

  testWidgets(
    'card + bonus 500, cart 1000 -> fallback 1000 (PaymentTotal удалён)',
    (tester) async {
      final checkout = CheckoutProvider();
      checkout.setDeliveryMethod('pickup-store');
      checkout.setPaymentMethod('card');
      checkout.setBonusAmount(500);
      checkout.setSelectedStore(
        const Store(
          id: 1,
          name: 'S',
          address: '',
          phone: '',
          workHours: '',
          lat: 0,
          lon: 0,
          storageDays: 3,
          pickupDate: '',
        ),
      );

      ApiService.setClient(_mock(orderId: 42));
      await checkout.ensureDraft(const [1]);

      await tester.pumpWidget(
        _wrap(
          checkout: checkout,
          cart: FakeCart(1000),
          currency: FakeCurrency('RUB', 1),
        ),
      );
      await tester.pumpAndSettle();

      // fallback = cart.finalTotal (1000), без PaymentTotal (сервер вычтет бонусы)
      expect(find.text('1000 ₽', findRichText: true), findsOneWidget);
    },
  );

  testWidgets(
    'yandex_split + bonus 500 -> кнопка "1000 ₽" (кредит, БЕЗ бонусов)',
    (tester) async {
      final checkout = CheckoutProvider();
      checkout.setDeliveryMethod('pickup-store');
      checkout.setPaymentMethod('yandex_split');
      checkout.setBonusAmount(500);
      checkout.setSelectedStore(
        const Store(
          id: 1,
          name: 'S',
          address: '',
          phone: '',
          workHours: '',
          lat: 0,
          lon: 0,
          storageDays: 3,
          pickupDate: '',
        ),
      );

      ApiService.setClient(_mock(orderId: 42));
      await checkout.ensureDraft(const [1]);

      await tester.pumpWidget(
        _wrap(
          checkout: checkout,
          cart: FakeCart(1000),
          currency: FakeCurrency('RUB', 1),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1000 ₽', findRichText: true), findsOneWidget);
    },
  );

  testWidgets(
    'create-flow: initiate -> data.order_id, create -> order_id в корне',
    (tester) async {
      final checkout = CheckoutProvider();
      checkout.setDeliveryMethod('pickup-store');
      checkout.setPaymentMethod('cod'); // cod -> ThankYou без WebView
      checkout.setSelectedStore(
        const Store(
          id: 1,
          name: 'S',
          address: '',
          phone: '',
          workHours: '',
          lat: 0,
          lon: 0,
          storageDays: 3,
          pickupDate: '',
        ),
      );

      Map<String, dynamic>? createBody;
      var initCount = 0;
      ApiService.setClient(
        _mock(
          orderId: 42,
          onCreate: (b) => createBody = b,
          onInitiate: () => initCount++,
        ),
      );
      await checkout.ensureDraft(const [1]);
      initCount = 0;

      await tester.pumpWidget(
        _wrap(
          checkout: checkout,
          cart: FakeCart(1000),
          currency: FakeCurrency('RUB', 1),
        ),
      );
      await tester.pumpAndSettle();

      // Диагностика: кнопка enabled, onPressed != null
      final btn = tester.widget<GradientButton>(find.byType(GradientButton));
      expect(
        btn.onPressed,
        isNotNull,
        reason: 'checkout button must be enabled',
      );
      await tester.tap(find.byType(InkWell).first);
      await tester.pump(); // _isLoading
      await tester.pump(const Duration(milliseconds: 100)); // initiate
      await tester.pump(const Duration(milliseconds: 100)); // create
      await tester.pump(const Duration(seconds: 1)); // navigation/snackbar

      expect(initCount, 1);
      expect(createBody, isNotNull);
      expect(createBody!['order_id'], 42);
      expect(createBody!['payment_method'], 'cod');
    },
  );

  testWidgets('create ошибка (500) -> без navigation, snackbar', (
    tester,
  ) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('cod');
    checkout.setSelectedStore(
      const Store(
        id: 1,
        name: 'S',
        address: '',
        phone: '',
        workHours: '',
        lat: 0,
        lon: 0,
        storageDays: 3,
        pickupDate: '',
      ),
    );

    ApiService.setClient(_mock(orderId: 42, createStatus: 500));
    await checkout.ensureDraft(const [1]);

    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(1000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    // Диагностика: кнопка enabled, onPressed != null
    final btn = tester.widget<GradientButton>(find.byType(GradientButton));
    expect(btn.onPressed, isNotNull, reason: 'checkout button must be enabled');
    await tester.tap(find.byType(GradientButton));
    await tester.pump(); // _isLoading
    await tester.pump(const Duration(milliseconds: 100)); // initiate
    await tester.pump(const Duration(milliseconds: 100)); // create
    await tester.pump(const Duration(seconds: 1)); // snackbar
    await tester.pump(const Duration(milliseconds: 100));

    // остались на CheckoutButton (без навигации)
    expect(find.byType(CheckoutButton), findsOneWidget);

    // Доиграть таймеры snackbar (3.6s auto-dismiss / 3s banner), иначе
    // !timersPending при dispose дерева.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('double-tap: create вызван ОДИН раз (isLoading guard)', (
    tester,
  ) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('cod');
    checkout.setSelectedStore(
      const Store(
        id: 1,
        name: 'S',
        address: '',
        phone: '',
        workHours: '',
        lat: 0,
        lon: 0,
        storageDays: 3,
        pickupDate: '',
      ),
    );

    var createCount = 0;
    ApiService.setClient(_mock(orderId: 42, onCreate: (_) => createCount++));
    await checkout.ensureDraft(const [1]);

    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(1000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    // Первый tap: _submitOrder ставит isLoading=true СИНХРОННО (до await).
    await tester.tap(find.byType(InkWell).first);
    // Второй tap сразу (без pump): isLoading уже true -> guard, create НЕ вызывается.
    await tester.tap(find.byType(GradientButton), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));

    expect(createCount, 1);
  });

  testWidgets('server-total: initiate.data.total -> приоритет (fallback 1000)', (
    tester,
  ) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('card');
    checkout.setBonusAmount(500); // сервер вернёт total=500
    checkout.setSelectedStore(
      const Store(
        id: 1,
        name: 'S',
        address: '',
        phone: '',
        workHours: '',
        lat: 0,
        lon: 0,
        storageDays: 3,
        pickupDate: '',
      ),
    );

    // create -> Completer (никогда): проверяем только serverTotal после initiate.
    final createNever = Completer<http.Response>();
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/orders/initiate')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'order_id': 42,
                'total': 777,
                'methods_available': ['card', 'podeli'],
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path.endsWith('/api/orders/create')) {
          return createNever.future;
        }
        return http.Response('{}', 200);
      }),
    );
    await checkout.ensureDraft(const [1]);

    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(1000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('777 ₽', findRichText: true), findsOneWidget);

    await tester.tap(find.byType(InkWell).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(checkout.serverTotal, 777.0);
    expect(checkout.methodsAvailable, ['card', 'podeli']);

    // dispose (create висит на createNever), затем отпустить
    await tester.pumpWidget(const SizedBox());
    createNever.complete(http.Response('{}', 500));
    await tester.pump();
  });
  testWidgets('initiate шлёт payment_method (yandex_split)', (tester) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('yandex_split');
    checkout.setSelectedStore(
      const Store(
        id: 1,
        name: 'S',
        address: '',
        phone: '',
        workHours: '',
        lat: 0,
        lon: 0,
        storageDays: 3,
        pickupDate: '',
      ),
    );

    Map<String, dynamic>? initiateBody;
    final createNever = Completer<http.Response>();
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.endsWith('/api/orders/initiate')) {
          initiateBody = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'order_id': 42, 'total': 1000},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path.endsWith('/api/orders/create')) {
          return createNever.future;
        }
        return http.Response('{}', 200);
      }),
    );
    await checkout.ensureDraft(const [1]);

    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(1000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(InkWell).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(initiateBody?['payment_method'], 'yandex_split');

    await tester.pumpWidget(const SizedBox());
    createNever.complete(http.Response('{}', 500));
    await tester.pump();
  });

  testWidgets('PRICE_CHANGED -> snackbar + re-init (reload)', (tester) async {
    final checkout = _PriceChangedCheckout();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('cod');
    checkout.setSelectedStore(
      const Store(
        id: 1,
        name: 'S',
        address: '',
        phone: '',
        workHours: '',
        lat: 0,
        lon: 0,
        storageDays: 3,
        pickupDate: '',
      ),
    );
    ApiService.setClient(
      _mock(orderId: 42, createStatus: 400, createErrorCode: 'PRICE_CHANGED'),
    );
    await checkout.ensureDraft(const [1]);
    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(1000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GradientButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100)); // initiate
    await tester.pump(const Duration(milliseconds: 100)); // create
    await tester.pump(const Duration(milliseconds: 900)); // delayed 800ms
    await tester.pump(const Duration(milliseconds: 100)); // ensureDraft
    await tester.pump(const Duration(seconds: 1));
    expect(checkout.reloadCalls, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('courier без даты/времени -> snackbar, без create', (
    tester,
  ) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('courier');
    checkout.setPaymentMethod('cod');
    var createCount = 0;
    ApiService.setClient(_mock(orderId: 42, onCreate: (_) => createCount++));
    await checkout.ensureDraft(const [1]);
    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(1000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GradientButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(createCount, 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('draftOk=false -> snackbar, без create', (tester) async {
    final checkout = _NoDraftCheckout();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('cod');
    checkout.setSelectedStore(
      const Store(
        id: 1,
        name: 'S',
        address: '',
        phone: '',
        workHours: '',
        lat: 0,
        lon: 0,
        storageDays: 3,
        pickupDate: '',
      ),
    );
    var createCount = 0;
    ApiService.setClient(_mock(orderId: 42, onCreate: (_) => createCount++));
    await checkout.ensureDraft(const [1]);
    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(1000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GradientButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(createCount, 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('create без order_id -> SnackBar, без навигации', (tester) async {
    final checkout = CheckoutProvider();
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('cod');
    checkout.setSelectedStore(
      const Store(
        id: 1,
        name: 'S',
        address: '',
        phone: '',
        workHours: '',
        lat: 0,
        lon: 0,
        storageDays: 3,
        pickupDate: '',
      ),
    );
    ApiService.setClient(_mock(orderId: 42, createOmitOrderId: true));
    await checkout.ensureDraft(const [1]);
    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: FakeCart(1000),
        currency: FakeCurrency('RUB', 1),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GradientButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CheckoutButton), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets(
    'selectedIds-снапшот: initiate шлёт только выбранные product_ids/items, '
    'а не live cart.checkedIds',
    (tester) async {
      final checkout = CheckoutProvider();
      checkout.setDeliveryMethod('pickup-store');
      checkout.setPaymentMethod('cod');
      checkout.setSelectedStore(
        const Store(
          id: 1,
          name: 'S',
          address: '',
          phone: '',
          workHours: '',
          lat: 0,
          lon: 0,
          storageDays: 3,
          pickupDate: '',
        ),
      );
      checkout.setFromInitiate({'total': 1000});

      Map<String, dynamic>? initiateBody;
      ApiService.setClient(
        _mock(orderId: 42, onInitiateBody: (b) => initiateBody = b),
      );
      final cart = FakeCart(
        1000,
        checked: [1, 2, 3],
        items: {1: 2, 2: 1, 3: 3},
      );

      await tester.pumpWidget(
        _wrap(
          checkout: checkout,
          cart: cart,
          currency: FakeCurrency('RUB', 1),
          selectedIds: const [1, 3],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(GradientButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 1));

      expect(initiateBody?['product_ids'], [1, 3]);
      expect(initiateBody?['items'], [
        {'product_id': 1, 'quantity': 2},
        {'product_id': 3, 'quantity': 3},
      ]);
    },
  );

  testWidgets('PRICE_CHANGED retry держит тот же selectedIds-снапшот', (
    tester,
  ) async {
    final checkout = _PriceChangedCheckout()..serverTotalValue = 1000;
    checkout.setDeliveryMethod('pickup-store');
    checkout.setPaymentMethod('cod');
    checkout.setSelectedStore(
      const Store(
        id: 1,
        name: 'S',
        address: '',
        phone: '',
        workHours: '',
        lat: 0,
        lon: 0,
        storageDays: 3,
        pickupDate: '',
      ),
    );
    final initiateBodies = <Map<String, dynamic>>[];
    ApiService.setClient(
      _mock(
        orderId: 42,
        createStatus: 400,
        createErrorCode: 'PRICE_CHANGED',
        onInitiateBody: initiateBodies.add,
      ),
    );
    final cart = FakeCart(1000, checked: [1, 2, 3], items: {1: 2, 2: 1, 3: 3});

    await tester.pumpWidget(
      _wrap(
        checkout: checkout,
        cart: cart,
        currency: FakeCurrency('RUB', 1),
        selectedIds: const [1, 3],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GradientButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100)); // initiate
    await tester.pump(const Duration(milliseconds: 100)); // create
    await tester.pump(const Duration(milliseconds: 900)); // delayed 800ms
    await tester.pump(const Duration(milliseconds: 100)); // re-init
    await tester.pump(const Duration(seconds: 1));

    expect(initiateBodies, hasLength(2));
    for (final body in initiateBodies) {
      expect(body['product_ids'], [1, 3]);
      expect(body['items'], [
        {'product_id': 1, 'quantity': 2},
        {'product_id': 3, 'quantity': 3},
      ]);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}

class _PriceChangedCheckout extends FakeCheckout {
  int reloadCalls = 0;
  @override
  Future<void> reload() async {
    reloadCalls++;
  }
}

class _NoDraftCheckout extends FakeCheckout {
  @override
  Future<bool> ensureDraft(
    List<int> productIds, {
    List<Map<String, dynamic>>? items,
    bool forceRecalc = false,
  }) async => false;
}
