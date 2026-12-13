import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/checkout/pickup_map_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _point(int id, String name) => {
  'id': id,
  'name': name,
  'address': 'Адрес $id',
  'lat': 53.23,
  'lng': 34.32,
  'type': 'pickup_point',
  'city': 'Брянск',
};

http.Client _mock({
  List<Map<String, dynamic>> points = const [],
  int status = 200,
  void Function(Uri)? onRequest,
}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    final p = req.url.path;
    if (p.contains('/api/pickup/points')) {
      if (status != 200) return _json({}, status);
      return _json({
        'success': true,
        'data': {'points': points, 'total': points.length, 'has_more': false},
      });
    }
    if (p.contains('/api/pickup/select')) {
      return _json({'success': true, 'data': <String, dynamic>{}});
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(pumpPickupMap(const PickupMapScreen()));
  for (var i = 0; i < 20; i++) {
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

  testWidgets('1. рендер -> не крашится', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. точки -> не крашится', (tester) async {
    ApiService.setClient(_mock(points: [_point(1, 'ПВЗ А')]));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('3. 500 -> не крашится', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. /api/pickup/points вызван', (tester) async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/pickup/points')) calls++;
        return _json({
          'success': true,
          'data': {'points': <dynamic>[], 'total': 0, 'has_more': false},
        });
      }),
    );
    await _pump(tester);
    expect(calls, greaterThanOrEqualTo(1));
  });

  testWidgets('5. длинный pump -> нет exception', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });
}
