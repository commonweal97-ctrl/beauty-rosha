import 'dart:convert';

import 'package:beauty_rosha/screens/service/service_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({int status = 200, void Function(Uri)? onRequest}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    final p = req.url.path;
    if (p.contains('/api/service/prices')) {
      if (status != 200) return _json({}, status);
      return _json({
        'success': true,
        'data': {
          'sharpening': <dynamic>[],
          'repairs': <dynamic>[],
          'courier': <String, dynamic>{},
          'contact': <String, dynamic>{},
        },
      });
    }
    if (p.contains('/api/delivery/courier-slots')) {
      return _json({'success': true, 'data': <dynamic>[]});
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(pumpService(const ServiceScreen()));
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

  testWidgets('1. рендер -> не крашится', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('2. 500 prices -> не крашится', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await _pump(tester);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('3. сервис вызван', (tester) async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/service/prices') ||
            req.url.path.contains('/api/delivery/courier-slots')) {
          calls++;
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await _pump(tester);
    expect(calls, greaterThanOrEqualTo(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('4. пустые списки -> не крашится', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.byType(Text).evaluate().isNotEmpty, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('5. длинный pump -> нет exception', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
