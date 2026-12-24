import 'dart:convert';

import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/orders_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:beauty_rosha/widgets/order_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';

/// Fake OrderRefreshProvider — без сети/prefs; notify вручную.
class FakeOrderRefresh extends OrderRefreshProvider {
  int notifyCount = 0;

  @override
  void notifyOrderChanged() {
    notifyCount++;
    super.notifyOrderChanged();
  }
}

Widget _wrap(OrderRefreshProvider refresh, {Key? key}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<OrderRefreshProvider>.value(value: refresh),
  ],
  child: pumpApp(OrderPreview(key: key)),
);

http.Client _mock({
  List<Map<String, dynamic>> orders = const [],
  Map<String, dynamic>? detailData,
  int historyStatus = 200,
  void Function()? onHistory,
}) {
  return MockClient((req) async {
    if (req.url.path.endsWith('/api/orders/history')) {
      onHistory?.call();
      if (historyStatus != 200) {
        return http.Response('{}', historyStatus);
      }
      return http.Response(
        jsonEncode({'success': true, 'data': orders}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (req.url.path.endsWith('/api/orders/detail')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': detailData ?? {'items': <dynamic>[]},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response('{}', 200);
  });
}

/// Стандартный pump для OrderPreview: 2 async-запроса (history + detail)
/// + setState. SkeletonBox вечный -> pumpAndSettle нельзя.
Future<void> _pumpOrderPreview(
  WidgetTester tester, {
  Duration wait = const Duration(milliseconds: 500),
}) async {
  // 2 async-запроса (history + detail) + setState -> 3 кадра.
  await tester.pump();
  await tester.pump(wait);
  await tester.pump(wait);
  await tester.pump(wait);
}

void main() {
  setUp(() async {
    // Изоляция static state (как checkout_button_test: F-1/F-2).
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
    ApiService.resetClient();
    await OrdersService.clearCache();
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
  });

  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    ApiService.resetClient();
  });

  testWidgets('пусто: orders=[] -> скрыт (нет "Заказы")', (tester) async {
    ApiService.setClient(_mock());
    await tester.pumpWidget(_wrap(FakeOrderRefresh()));
    await _pumpOrderPreview(tester);

    expect(find.text('Заказы'), findsNothing);
    expect(find.text('Все заказы →'), findsNothing);
  });

  testWidgets('заказ: статус, номер, «Все заказы», images', (tester) async {
    ApiService.setClient(
      _mock(
        orders: [
          {
            'id': 42,
            'status': 'processing',
            'status_text': 'Готовим к самовывозу',
            'status_color': '#004085',
            'delivery_method': 'pickup-store',
            'created_at': '2026-12-12T10:30:00',
          },
        ],
        detailData: {
          'items': [
            {'main_image_thumb': 'https://cdn.example.com/1.webp'},
          ],
        },
      ),
    );

    await tester.pumpWidget(_wrap(FakeOrderRefresh()));
    await _pumpOrderPreview(tester);

    expect(find.text('Заказы'), findsOneWidget);
    expect(find.text('Готовим к самовывозу'), findsOneWidget);
    expect(find.textContaining('#42 от'), findsOneWidget);
    expect(find.text('Все заказы →'), findsOneWidget);
    expect(find.byType(ImageLoader), findsOneWidget);
  });

  testWidgets('ошибка history (500) -> скрыт, без краша', (tester) async {
    ApiService.setClient(_mock(historyStatus: 500));
    await tester.pumpWidget(_wrap(FakeOrderRefresh()));
    await _pumpOrderPreview(tester);
    // 500 -> retry с backoff (~1+2s), затем failure -> _lastOrder=null (SizedBox.shrink)
    await tester.pump(const Duration(seconds: 3));

    expect(find.text('Заказы'), findsNothing);
  });

  testWidgets('статусы/доставка: таблица', (tester) async {
    final cases = <Map<String, dynamic>, String>{
      {
        'status': 'pending',
        'status_text': 'Черновик',
        'status_color': '#004085',
        'delivery_method': 'courier',
      }: 'Черновик',
      {
        'status': 'awaiting_payment',
        'status_text': 'Ожидает оплаты',
        'status_color': '#856404',
        'delivery_method': 'pickup-store',
      }: 'Ожидает оплаты',
      {
        'status': 'completed',
        'status_text': 'Уже доставили',
        'status_color': '#155724',
        'delivery_method': 'courier',
      }: 'Уже доставили',
    };
    for (final entry in cases.entries) {
      // static _cache между итерациями: clear, иначе cache hit -> старый статус.
      ApiService.clearCache();
      await OrdersService.clearCache();
      ApiService.setClient(
        _mock(
          orders: [
            {...entry.key, 'id': 1, 'created_at': '2026-12-12T10:00:00'},
          ],
        ),
      );
      // key: новый State на каждую итерацию (иначе _lastOrder от предыдущей).
      await tester.pumpWidget(
        _wrap(FakeOrderRefresh(), key: ValueKey(entry.key)),
      );
      await _pumpOrderPreview(tester, wait: const Duration(seconds: 1));
      expect(
        find.text(entry.value),
        findsOneWidget,
        reason: 'status=${entry.key}',
      );
    }
  });

  testWidgets('OrderRefresh.notify -> reload (history 2 раза)', (tester) async {
    var historyCalls = 0;
    ApiService.setClient(_mock(onHistory: () => historyCalls++));

    final refresh = FakeOrderRefresh();
    await tester.pumpWidget(_wrap(refresh));
    await _pumpOrderPreview(tester);
    expect(historyCalls, 1);

    refresh.notifyOrderChanged();
    await _pumpOrderPreview(tester);
    expect(historyCalls, 2);
    expect(refresh.notifyCount, 1);
  });
}
