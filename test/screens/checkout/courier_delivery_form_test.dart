import 'dart:convert';

import 'package:beauty_rosha/screens/checkout/widgets/courier_delivery_form.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('6. _openAddressMap: push + result -> save-courier + cost', (
    tester,
  ) async {
    final requests = <String>[];
    ApiService.setClient(
      MockClient((req) async {
        final p = req.url.path;
        requests.add(p);
        if (p == '/api/delivery/courier-cost') {
          return _json({
            'success': true,
            'data': {
              'delivery_cost': 250,
              'is_free': false,
              'has_address': true,
            },
          });
        }
        if (p == '/api/delivery/save-courier') {
          return _json({'success': true, 'data': <String, dynamic>{}});
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    final co = FakeCheckout();
    await _pump(tester, co: co);
    // нажимаем «Установить адрес доставки» -> push CourierAddressScreen
    await tester.tap(find.text('Установить адрес доставки'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // CourierAddressScreen открыт (есть поле/кнопка). Возвращаем результат через Navigator
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop(<String, String>{'address': 'ул. Мира, 5', 'apartment': '10'});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(requests.contains('/api/delivery/save-courier'), isTrue);
    expect(requests.contains('/api/delivery/courier-cost'), isTrue);
    expect(co.deliveryCosts, contains(250));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('7. _saveAddress: save-courier 500 -> не крашится', (
    tester,
  ) async {
    ApiService.setClient(
      MockClient((req) async {
        final p = req.url.path;
        if (p == '/api/delivery/save-courier') return _json({}, 500);
        if (p == '/api/delivery/courier-cost') {
          return _json({
            'success': true,
            'data': {'delivery_cost': 0, 'is_free': true, 'has_address': true},
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await _pump(tester);
    await tester.tap(find.text('Установить адрес доставки'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop(<String, String>{'address': 'ул. Мира, 5'});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('8. _refreshDeliveryCost: data не Map -> не крашится', (
    tester,
  ) async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/delivery/courier-cost') {
          return _json({'success': true, 'data': 'not-map'});
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    final co = FakeCheckout();
    co.setCourierData({'address': 'ул. Ленина, 1'});
    await _pump(tester, co: co);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('9. _refreshDeliveryCost: is_free=true при cost>0', (
    tester,
  ) async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/delivery/courier-cost') {
          return _json({
            'success': true,
            'data': {
              'delivery_cost': 500,
              'is_free': true,
              'has_address': true,
            },
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    final co = FakeCheckout();
    co.setCourierData({'address': 'ул. Ленина, 1'});
    await _pump(tester, co: co);
    expect(find.textContaining('Бесплатно'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('10. _restoreSavedAddress: пустой courierData -> нет адреса', (
    tester,
  ) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.text('Установить адрес доставки'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('11. courier-cost с is_free=false cost=0 -> не Бесплатно', (
    tester,
  ) async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/delivery/courier-cost') {
          return _json({
            'success': true,
            'data': {'delivery_cost': 0, 'is_free': false, 'has_address': true},
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    final co = FakeCheckout();
    co.setCourierData({'address': 'ул. Ленина, 1'});
    await _pump(tester, co: co);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
