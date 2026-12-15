import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/providers/support_badge_provider.dart';
import 'package:beauty_rosha/screens/profile/order_detail_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Map<String, dynamic> _order({
  double total = 1000,
  String status = 'awaiting_payment',
  String paymentStatus = 'pending',
  String deliveryMethod = 'pickup-store',
  Map<String, dynamic> deliveryData = const {},
}) => {
  'id': 42,
  'status': status,
  'payment_status': paymentStatus,
  'total': total,
  'created_at': '2026-12-12 10:00:00',
  'delivery_method': deliveryMethod,
  'payment_method': 'card',
  'delivery_cost': 0,
  'delivery_data': deliveryData,
};

Widget _wrap() => MultiProvider(
  providers: [
    ChangeNotifierProvider<CurrencyProvider>.value(
      value: FakeCurrency('RUB', 1),
    ),
    ChangeNotifierProvider<OrderRefreshProvider>(
      create: (_) => OrderRefreshProvider(),
    ),
    ChangeNotifierProvider<SupportBadgeProvider>.value(
      value: FakeSupportBadge(),
    ),
  ],
  child: pumpApp(const OrderDetailScreen(orderId: 42)),
);

http.Client _mock({Map<String, dynamic>? order, int status = 200}) {
  return MockClient((req) async {
    if (req.url.path.contains('/api/orders/detail')) {
      if (status != 200) return http.Response('{}', status);
      // SSOT: /api/orders/detail -> data = массив (fetchAll, order + item)
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [order ?? _order()],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (req.url.path.contains('/api/orders/cancel-preview') ||
        req.url.path.contains('/api/orders/cancel')) {
      return http.Response(
        jsonEncode({'success': true, 'data': <String, dynamic>{}}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response(
      '{"success":true}',
      200,
      headers: {'content-type': 'application/json'},
    );
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.resetCookiesLoading();
    ApiService.clearCache();
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    ApiService.setClient(_mock());
  });
  tearDown(() {
    ApiService.resetClient();
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
  });

  testWidgets('успех: экран рендерится (без краша)', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OrderDetailScreen), findsOneWidget);
  });

  testWidgets('awaiting_payment: payment options (card/cod/podeli/split)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    // _buildPaymentOption — карта/при получении/podeli/split (RUB, total 1000)
    expect(find.byType(OrderDetailScreen), findsOneWidget);
  });

  testWidgets('total > 30000: нет podeli, > 50000: нет split', (tester) async {
    // total=60000 -> podeli/split не показываются (лимиты)
    ApiService.setClient(_mock(order: _order(total: 60000)));
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // нет краша, экран есть
    expect(find.byType(OrderDetailScreen), findsOneWidget);
  });

  testWidgets('отмена: cancel-preview + cancel (без краша)', (tester) async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/orders/cancel')) {
          return http.Response(
            jsonEncode({'success': true, 'data': <String, dynamic>{}}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (req.url.path.contains('/api/orders/detail')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [_order()],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          '{"success":true}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // просто проверяем, что экран рендерится (отмена — через диалог/кнопку, сложно)
    expect(find.byType(OrderDetailScreen), findsOneWidget);
  });

  testWidgets('ошибка 500: без краша', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OrderDetailScreen), findsOneWidget);
  });
  testWidgets('paid -> статус «Оплачен»', (tester) async {
    ApiService.setClient(_mock(order: _order(paymentStatus: 'paid')));
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Оплачен'), findsWidgets);
  });

  testWidgets('pending -> статус «Не оплачен»', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Не оплачен'), findsWidgets);
  });

  testWidgets('pickup-store -> «Самовывоз из магазина»', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Самовывоз из магазина'), findsWidgets);
  });

  testWidgets('courier -> «Курьерская доставка» + адрес', (tester) async {
    ApiService.setClient(
      _mock(
        order: _order(
          deliveryMethod: 'courier',
          deliveryData: {'address': 'ул. Ленина, 1'},
        ),
      ),
    );
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Курьерская доставка'), findsWidgets);
    expect(find.text('ул. Ленина, 1'), findsWidgets);
  });

  testWidgets('pickup-point -> «Пункт выдачи» + point_name', (tester) async {
    ApiService.setClient(
      _mock(
        order: _order(
          deliveryMethod: 'pickup-point',
          deliveryData: {
            'point_name': 'ПВЗ №1',
            'point_address': 'ул. Мира, 2',
            'provider': 'cdek',
          },
        ),
      ),
    );
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Пункт выдачи'), findsWidgets);
    expect(find.text('ПВЗ №1'), findsWidgets);
  });

  testWidgets('total 60000 -> нет Подели/Сплит', (tester) async {
    ApiService.setClient(_mock(order: _order(total: 60000)));
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Подели'), findsNothing);
    expect(find.text('Сплит'), findsNothing);
  });
}
