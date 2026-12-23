import 'dart:convert';

import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock() => MockClient((req) async {
  return _json({'success': true, 'data': <String, dynamic>{}});
});

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(pumpMainShell(const MainShell()));
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  // исчерпать Timer(5s) из _initApp
  await tester.pump(const Duration(seconds: 6));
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

  testWidgets('2. BottomNav/вкладки', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(find.byType(Text).evaluate().isNotEmpty, isTrue);
  });

  testWidgets('3. переключение вкладки не крашит', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    // тап по любой иконке навигации
    final navIcons = find.byType(Icon);
    if (navIcons.evaluate().length > 2) {
      await tester.tap(navIcons.at(1), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. checkAuth/loadCartCount (api вызван)', (tester) async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        calls++;
        return _json({'success': true, 'data': <String, dynamic>{}});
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
