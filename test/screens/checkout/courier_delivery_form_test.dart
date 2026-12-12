import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/screens/checkout/widgets/courier_delivery_form.dart';
import 'package:beauty_rosha/services/api_service.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({int costStatus = 200, double cost = 0}) {
  return MockClient((req) async {
    final p = req.url.path;
    if (p == '/api/delivery/courier-cost') {
      if (costStatus != 200) return _json({}, costStatus);
      return _json({
        'success': true,
        'data': {
          'delivery_cost': cost,
          'is_free': cost == 0,
          'has_address': true,
        },
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(
  WidgetTester tester, {
  FakeCheckout? co,
  FakeCart? cart,
}) async {
  await tester.pumpWidget(
    pumpCourier(const CourierDeliveryForm(), checkout: co, cart: cart),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
  });

  tearDown(() {
    ApiService.setClient(http.Client());
  });

  testWidgets('1. без адреса -> «Установить адрес доставки»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.text('Установить адрес доставки'), findsOneWidget);
  });

  testWidgets('2. saved address -> «Изменить адрес доставки»', (tester) async {
    ApiService.setClient(_mock());
    final co = FakeCheckout();
    co.setCourierData({'address': 'ул. Ленина, 1'});
    await _pump(tester, co: co);
    expect(find.text('Изменить адрес доставки'), findsOneWidget);
  });

  testWidgets('3. courier-cost 500 -> не крашится', (tester) async {
    ApiService.setClient(_mock(costStatus: 500));
    final co = FakeCheckout();
    co.setCourierData({'address': 'ул. Ленина, 1'});
    await _pump(tester, co: co);
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. cost=300 -> setDeliveryCost(300)', (tester) async {
    ApiService.setClient(_mock(cost: 300));
    final co = FakeCheckout();
    co.setCourierData({'address': 'ул. Ленина, 1'});
    await _pump(tester, co: co);
    expect(co.deliveryCosts, contains(300));
  });

  testWidgets('5. cost=0 -> isFree (Бесплатно)', (tester) async {
    ApiService.setClient(_mock());
    final co = FakeCheckout();
    co.setCourierData({'address': 'ул. Ленина, 1'});
    await _pump(tester, co: co);
    // при 0 cost — текст «Бесплатно» или 0
    expect(find.textContaining('Бесплатно'), findsWidgets);
  });
}
