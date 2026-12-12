import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/profile/purchases_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _item(int id, String name) => {
  'product': {
    'id': id,
    'name': name,
    'slug': 'p$id',
    'price': 100,
    'main_image': '',
  },
  'purchase_info': {'purchase_date': '2026-12-01'},
};

http.Client _mock({
  List<Map<String, dynamic>> items = const [],
  int status = 200,
}) {
  return MockClient((req) async {
    if (req.url.path.contains('/api/purchases/items')) {
      if (status != 200) return _json({}, status);
      return _json({
        'success': true,
        'data': {
          'items': items,
          'has_more': false,
          'stats': <String, dynamic>{},
        },
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(pumpPurchases(const PurchasesScreen()));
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

  testWidgets('2. список -> товар', (tester) async {
    ApiService.setClient(_mock(items: [_item(1, 'Товар А')]));
    await _pump(tester);
    expect(find.text('Товар А'), findsWidgets);
  });

  testWidgets('3. 500 -> не крашится', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. два товара', (tester) async {
    ApiService.setClient(_mock(items: [_item(1, 'А'), _item(2, 'Б')]));
    await _pump(tester);
    expect(find.text('А'), findsWidgets);
    expect(find.text('Б'), findsWidgets);
  });

  testWidgets('5. сервис вызван', (tester) async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/purchases/items')) {
          calls++;
          return _json({
            'success': true,
            'data': {
              'items': <dynamic>[],
              'has_more': false,
              'stats': <String, dynamic>{},
            },
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await _pump(tester);
    expect(calls, greaterThanOrEqualTo(1));
  });
}
