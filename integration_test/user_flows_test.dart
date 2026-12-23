import 'dart:convert';

import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/rateable_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../test/helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Widget _loginFlow() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<CityProvider>.value(value: FakeCity()),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
    ],
    child: pumpApp(const LoginScreen()),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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

  testWidgets('login flow: email -> OtpScreen (навигация)', (tester) async {
    ApiService.setClient(
      MockClient((req) async {
        final p = req.url.path;
        if (p == '/api/auth/check-user') {
          return _json({
            'success': true,
            'data': {'exists': true, 'user_id': 1},
          });
        }
        if (p == '/api/auth/check') {
          return _json({
            'success': true,
            'data': {
              'user_email': 'test@mail.ru',
              'has_email': true,
              'user_name': 'Test',
              'methods': {'pin': false},
            },
          });
        }
        if (p == '/api/auth/send-otp') {
          return _json({
            'success': true,
            'data': {'ok': true},
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );

    await tester.pumpWidget(_loginFlow());
    await tester.pump(const Duration(milliseconds: 100));

    // email-режим
    await tester.tap(find.text('Почта'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField).first, 'test@mail.ru');
    await tester.pump(const Duration(milliseconds: 200));

    final btn = find.byType(ElevatedButton).first;
    await tester.ensureVisible(btn);
    await tester.tap(btn);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // OtpScreen: «Подтвердить код»
    expect(find.text('Подтвердить код'), findsWidgets);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('pumpAndSettle: login screen стабилен', (tester) async {
    ApiService.setClient(
      MockClient(
        (req) async => _json({'success': true, 'data': <String, dynamic>{}}),
      ),
    );
    await tester.pumpWidget(_loginFlow());
    await tester.pumpAndSettle();
    expect(find.text('Телефон'), findsWidgets);
  });
}
