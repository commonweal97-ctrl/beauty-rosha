import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/auth/country_select_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({void Function(Uri)? onRequest}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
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

  testWidgets('1. рендер: «Добро пожаловать» + страны', (tester) async {
    ApiService.setClient(_mock());
    await tester.pumpWidget(pumpCountrySelect(const CountrySelectScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Добро пожаловать!'), findsOneWidget);
    expect(find.text('Россия'), findsOneWidget);
    expect(find.text('Беларусь'), findsOneWidget);
    expect(find.text('Казахстан'), findsOneWidget);
  });

  testWidgets('2. /api/currency/set доступен (контракт)', (tester) async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/currency/set')) calls++;
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await ApiService.post('/api/currency/set', {'currency': 'BYN'});
    expect(calls, 1);
  });

  testWidgets('5. все 3 страны видны', (tester) async {
    ApiService.setClient(_mock());
    await tester.pumpWidget(pumpCountrySelect(const CountrySelectScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Россия'), findsWidgets);
    expect(find.textContaining('Беларусь'), findsWidgets);
    expect(find.textContaining('Казахстан'), findsWidgets);
  });
}
