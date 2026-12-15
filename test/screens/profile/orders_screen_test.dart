import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/profile/orders_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

String _statusText(String status) {
  switch (status) {
    case 'pending':
      return 'Черновик';
    case 'awaiting_payment':
      return 'Ожидает оплаты';
    case 'cancelled':
      return 'Отменён';
    case 'returned':
      return 'Возвращён';
    case 'completed':
      return 'Уже доставили';
    case 'processing':
      return 'Собираем ваш заказ';
    case 'shipping':
      return 'Доставляется';
    case 'ready_pickup':
      return 'Прибыл в пункт выдачи';
    default:
      return 'В обработке';
  }
}

String _statusColor(String status) {
  if (status == 'awaiting_payment') return '#856404';
  if (status == 'cancelled') return '#B0B0B0';
  if (status == 'completed') return '#155724';
  return '#004085';
}

Map<String, dynamic> _order(int id, {String status = 'completed'}) => {
  'id': id,
  'status': status,
  'status_text': _statusText(status),
  'status_color': _statusColor(status),
  'payment_status': status == 'completed' ? 'paid' : 'pending',
  'delivery_method': 'courier',
  'delivery_text': 'Курьерская доставка',
  'total': 1000,
  'created_at': '2026-12-01T10:00:00',
};

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({
  List<Map<String, dynamic>> orders = const [],
  int historyStatus = 200,
}) {
  return MockClient((req) async {
    final p = req.url.path;
    if (p == '/api/orders/history') {
      if (historyStatus != 200) return _json({}, historyStatus);
      return _json({
        'success': true,
        'data': {'orders': orders},
      });
    }
    if (p == '/api/orders/batch-details') {
      return _json({
        'success': true,
        'data': {'orders': <dynamic>[]},
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester, {FakeOrderRefresh? or}) async {
  await tester.pumpWidget(pumpOrders(const OrdersScreen(), orderRefresh: or));
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    ApiService.clearCache();
  });

  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    ApiService.setClient(http.Client());
  });

  testWidgets('1. загрузка -> заказ виден', (tester) async {
    ApiService.setClient(_mock(orders: [_order(1)]));
    await _pump(tester);
    expect(find.textContaining('Заказ'), findsWidgets);
  });

  testWidgets('2. пусто -> «У вас пока нет заказов»', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.text('У вас пока нет заказов'), findsOneWidget);
  });

  testWidgets('3. 500 -> snackbar (ошибка)', (tester) async {
    ApiService.setClient(_mock(historyStatus: 500));
    await tester.pumpWidget(pumpOrders(const OrdersScreen()));
    await tester.pump(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('Не удалось загрузить заказы'), findsWidgets);
  });

  testWidgets('4. статус «Ожидает оплаты»', (tester) async {
    ApiService.setClient(
      _mock(orders: [_order(1, status: 'awaiting_payment')]),
    );
    await _pump(tester);
    expect(find.text('Ожидает оплаты'), findsWidgets);
  });

  testWidgets('5. notify -> слушатель сработал (refreshCount)', (tester) async {
    ApiService.setClient(_mock());
    final or = FakeOrderRefresh();
    await _pump(tester, or: or);
    or.notifyOrderChanged();
    await tester.pump(const Duration(milliseconds: 200));
    expect(or.refreshCount, 1);
    expect(or.notified, 1);
  });
}
