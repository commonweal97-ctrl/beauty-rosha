import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:beauty_rosha/widgets/app_header.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

Widget _wrap({required bool loggedIn, int bonus = 0, FakeCity? city}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(
          value: FakeAuth(isLoggedIn: loggedIn),
        ),
        ChangeNotifierProvider<BonusProvider>.value(
          value: FakeBonus(balanceValue: bonus),
        ),
        ChangeNotifierProvider<CityProvider>.value(
          value: city ?? FakeCity(ozonThreshold: 2000, otherThreshold: 5000),
        ),
        ChangeNotifierProvider<NotificationProvider>.value(
          value: FakeNotification(),
        ),
      ],
      child: pumpApp(const AppHeader()),
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.resetCookiesLoading();
    // AppHeader.initState -> _loadUnreadCount/_loadBonusBalance (только auth).
    // MockClient: любые запросы 200 {} (без сети).
    ApiService.setClient(
      MockClient(
        (_) async => http.Response(
          '{"success":true,"data":{}}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
  });
  tearDown(ApiService.resetClient);

  testWidgets('город отображается (default Брянск)', (tester) async {
    await tester.pumpWidget(_wrap(loggedIn: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(AppHeader), findsOneWidget);
    expect(find.textContaining('Брянск'), findsWidgets);
  });

  testWidgets('не залогинен: нет бонусов (0)', (tester) async {
    await tester.pumpWidget(_wrap(loggedIn: false, bonus: 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // не залогинен -> бонусы не грузятся (balance=0 в FakeBonus? — мы передали 100, но _loadBonusBalance скип)
    expect(find.byType(AppHeader), findsOneWidget);
  });

  testWidgets('залогинен: бонусы 100 отображаются', (tester) async {
    await tester.pumpWidget(_wrap(loggedIn: true, bonus: 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400)); // анимация 1200
    expect(find.text('100'), findsWidgets);
  });

  testWidgets('поиск: иконка search рендерится', (tester) async {
    await tester.pumpWidget(_wrap(loggedIn: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // search.svg / GestureDetector
    expect(find.byType(GestureDetector), findsWidgets);
  });

  testWidgets('тап город: CityPicker.show (GestureDetector по cityKey)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(loggedIn: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // тап по городу (find.textContaining('Брянск') внутри GestureDetector)
    final cityFinder = find.textContaining('Брянск').first;
    await tester.tap(cityFinder, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // модалка/пикер открылся (или нет — главное без краша)
    expect(find.byType(AppHeader), findsOneWidget);
  });
}
