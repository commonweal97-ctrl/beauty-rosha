import 'package:beauty_rosha/screens/checkout/widgets/courier_address_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:beauty_rosha/services/geolocation_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_http.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/pump_app.dart';

Widget _wrap({String initialAddress = ''}) =>
    pumpApp(CourierAddressScreen(initialAddress: initialAddress));

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    // Платформа недоступна -> Geolocation null (без падения initState).
    GeolocationService.setClient(FakeGeolocationClient());
    ApiService.clearCache();
    // save-method / save-payment-method — fire-and-forget, не шумим 400.
    ApiService.setClient(
      MockClient((req) async => http.Response('{"success":true}', 200)),
    );
    // Тайлы FlutterMap (OSM) -> 1x1 PNG, без сети/400.
    HttpOverrides.global = FakeHttpOverrides();
  });

  tearDown(() async {
    GeolocationService.resetClient();
    CourierAddressScreen.resetGeocoding();
    await ApiService.clearSession();
    HttpOverrides.global = null;
  });

  testWidgets('невалидный адрес -> кнопка подтверждения disabled', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(initialAddress: 'ул.'));
    await tester.pump(const Duration(milliseconds: 100));

    // кнопка «Продолжить» — disabled (onPressed == null) при невалидном адресе
    final btn = find.widgetWithText(ElevatedButton, 'Продолжить');
    expect(btn, findsOneWidget);
    final w = tester.widget<ElevatedButton>(btn);
    expect(w.onPressed, isNull);
  });

  testWidgets('валидный адрес -> tap «Подтвердить» -> детали (квартира)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(initialAddress: 'г Брянск, ул. Ленина, 1'));
    await tester.pump(const Duration(milliseconds: 100));

    final btn = find.widgetWithText(ElevatedButton, 'Продолжить');
    expect(btn, findsOneWidget);
    await tester.tap(btn);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));

    // _showDetails = true -> поле «Квартира»
    expect(find.textContaining('Квартира'), findsOneWidget);
  });
}
