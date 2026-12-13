import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/profile/offline_purchases_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _purchase(int id, String shop) => {
  'id': id,
  'shop_name': shop,
  'total': 500,
  'purchase_date': '2026-12-01',
  'check_id': 'CHK$id',
  'items': <dynamic>[],
};

http.Client _mock({
  List<Map<String, dynamic>> purchases = const [],
  int status = 200,
}) {
  return MockClient((req) async {
    if (req.url.path.contains('/api/offline-purchases/my-list')) {
      if (status != 200) return _json({}, status);
      return _json({
        'success': true,
        'data': {'purchases': purchases, 'pages': 1},
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(pumpOffline(const OfflinePurchasesScreen()));
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    ApiService.clearCache();
    ApiService.resetCookiesLoading();
    await ApiService.clearSession();
  });
  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    ApiService.setClient(http.Client());
  });

  testWidgets('1. пусто -> не крашится', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. покупка -> shop_name виден', (tester) async {
    ApiService.setClient(_mock(purchases: [_purchase(1, 'Магазин А')]));
    await _pump(tester);
    expect(find.textContaining('Магазин А'), findsWidgets);
  });

  testWidgets('3. 500 -> не крашится', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. две покупки', (tester) async {
    ApiService.setClient(
      _mock(purchases: [_purchase(1, 'Магазин А'), _purchase(2, 'Магазин Б')]),
    );
    await _pump(tester);
    expect(find.textContaining('Магазин А'), findsWidgets);
    expect(find.textContaining('Магазин Б'), findsWidgets);
  });

  testWidgets('5. сервис вызван', (tester) async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/offline-purchases/my-list')) calls++;
        return _json({
          'success': true,
          'data': {'purchases': <dynamic>[], 'pages': 1},
        });
      }),
    );
    await _pump(tester);
    expect(calls, greaterThanOrEqualTo(1));
  });
}
