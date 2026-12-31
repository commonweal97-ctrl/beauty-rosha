// integration_test/sc_03_cart_guest_to_user_test.dart
//
// SC-03 (Flutter): корзина guest→user — реальный UI + реальный API
// тестового стенда (TESTING=true, БД commonu1_test, без реальных оплат).
//
// Сценарий «как пользователь»:
//   Given: гость на карточке товара (товар с остатком из commonu1_test);
//   When:  «Добавить в корзину» → «В корзине ›», открыть корзину
//          → «К оформлению …» (гость) → вход по email → «Продолжить»
//          → 6-значный код из БД (otp_codes.type='login') → «Подтвердить код»;
//   Then:  товар тот же (product_id, quantity=1) в корзине пользователя
//          (GET /api/cart/items: is_authenticated=true, CartProvider.totalCount=1,
//          экран корзины показывает товар), cart_items в БД, guest_carts/
//          guest_cart_items очищены (без дублей), OTP удалён, локальная
//          гостевая корзина в SharedPreferences очищена.
//
// ВАЖНО: тест пишет в БД — только тестовый стенд!
// Гварды: E2E_SC03_ALLOW=1 (или E2E_SC01_ALLOW=1) + E2E_BASE_URL (не прод) +
// helper URL.
//
// Запуск (Mac, iOS-симулятор):
//   1) на Beget поднять стенд:
//      SC01_LOCAL_TEST=1 SC01_MAIL_LOG=/tmp/sc01_mail.log \
//        php8.5 -S 127.0.0.1:18099 -t . tests/e2e/router.testing.php
//   2) на Mac пробросить порт: ssh -N -L 127.0.0.1:18099:127.0.0.1:18099 beget
//   3) на Mac запустить host-bridge:
//      dart run tool/sc01_helper_server.dart
//   4) на Mac:
//      flutter test integration_test/sc_03_cart_guest_to_user_test.dart \
//        -d <iOS simulator id> \
//        --dart-define=E2E_SC03_ALLOW=1 \
//        --dart-define=E2E_BASE_URL=http://127.0.0.1:18099 \
//        --dart-define=E2E_SC01_HELPER_URL=http://127.0.0.1:8098
import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/core/app_theme.dart';
import 'package:beauty_rosha/core/navigation.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/providers/profile_refresh_provider.dart';
import 'package:beauty_rosha/providers/rateable_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/providers/support_badge_provider.dart';
import 'package:beauty_rosha/providers/theme_provider.dart';
import 'package:beauty_rosha/providers/waitlist_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/auth/otp_screen.dart';
import 'package:beauty_rosha/screens/cart/cart_screen.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/services/api/api_session.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers/fakes.dart';
import 'helpers.dart';

/// Собирает приложение для SC-03: реальные AuthProvider/CartProvider +
/// реальный HTTP-транспорт (Sc01StandClient), остальные провайдеры — фейки.
Widget _buildSc03App({
  required AuthProvider auth,
  required CartProvider cart,
  required String slug,
  required GlobalKey shotKey,
}) {
  return RepaintBoundary(
    key: shotKey,
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<CartProvider>.value(value: cart),
        ChangeNotifierProvider<CurrencyProvider>.value(
          value: FakeCurrency('RUB', 1),
        ),
        ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
        ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
        ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
        ChangeNotifierProvider<FavoriteBrandsProvider>.value(
          value: FakeFavoriteBrands(),
        ),
        ChangeNotifierProvider<NotificationProvider>.value(
          value: FakeNotification(),
        ),
        ChangeNotifierProvider<SupportBadgeProvider>.value(
          value: FakeSupportBadge(),
        ),
        ChangeNotifierProvider<CityProvider>.value(value: FakeCity()),
        ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
        ChangeNotifierProvider<ProfileRefreshProvider>.value(
          value: FakeProfileRefresh(),
        ),
        ChangeNotifierProvider<ProfileRecommendationProvider>.value(
          value: FakeProfileRecommendation(),
        ),
        ChangeNotifierProvider<WaitlistProvider>.value(value: FakeWaitlist()),
        ChangeNotifierProvider<OrderRefreshProvider>.value(
          value: FakeOrderRefresh(),
        ),
      ],
      child: MaterialApp(
        navigatorKey: appNavigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: ProductDetailScreen(slug: slug),
      ),
    ),
  );
}

Future<void> _unfocus(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump(const Duration(milliseconds: 300));
}

String _cookieValue(String? cookies, String name) {
  if (cookies == null) return '';
  for (final part in cookies.split('; ')) {
    final idx = part.indexOf('=');
    if (idx <= 0) continue;
    if (part.substring(0, idx) == name) return part.substring(idx + 1);
  }
  return '';
}

bool _hasCartItem(Object? items, int productId, int qty) {
  if (items is! List) return false;
  for (final item in items) {
    if (item is! Map) continue;
    final id = (item['product_id'] as num?)?.toInt();
    final q = (item['quantity'] as num?)?.toInt();
    if (id == productId && q == qty) return true;
  }
  return false;
}

Future<void> _waitForCondition(
  WidgetTester tester,
  Future<bool> Function() condition, {
  required String description,
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (await condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  fail('SC-03 timeout: $description');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final guardError = sc03GuardError();

  testWidgets('SC-03: гость добавляет → OTP-логин → корзина сохраняется', (
    tester,
  ) async {
    const baseUrl = kE2eBaseUrl;
    final helper = Sc01HelperClient(baseUrl: kSc01HelperUrl);
    final runId =
        '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-'
        '${DateTime.now().microsecond % 1000}';
    final email = 'sc03-$runId@example.test';
    final slug = 'sc03-$runId';

    var userId = 0;
    var productId = 0;
    var guestToken = '';
    var appPumped = false;
    AuthProvider? auth;
    CartProvider? cart;

    try {
      // Given: тестовый товар с остатком + тестовый пользователь (test DB).
      final product = await helper.sc03Product(slug);
      productId = (product['product_id'] as num).toInt();
      final productName = product['name'] as String;
      final productStock = (product['stock'] as num).toInt();
      expect(productId, greaterThan(0));
      expect(productStock, greaterThan(0));

      final seeded = await helper.seedLogin(email: email);
      userId = (seeded['user_id'] as num).toInt();
      expect(userId, greaterThan(0));

      SharedPreferences.setMockInitialValues(<String, Object>{});
      SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
      ApiService.stopHealthCheck();
      ApiService.clearCache();
      ApiService.resetCookiesLoading();
      ApiService.client = Sc01StandClient(baseUrl);
      await ApiService.loadCookies();

      auth = AuthProvider();
      cart = CartProvider()..listenToAuth(auth);

      final shotKey = GlobalKey();
      await tester.pumpWidget(
        _buildSc03App(auth: auth, cart: cart, slug: slug, shotKey: shotKey),
      );
      appPumped = true;

      // ── Given: гость на карточке товара ──────────────────────────────
      await pumpSc01Until(
        tester,
        () =>
            find.text('Добавить в корзину').evaluate().isNotEmpty &&
            find.text('Купить сейчас').evaluate().isNotEmpty,
        description:
            'карточка товара: кнопки «Купить сейчас» / «Добавить в корзину»',
      );
      expect(auth.isLoggedIn, isFalse);
      expect(cart.totalCount, 0);
      await sc01CaptureAndSend(shotKey, helper, 'sc03-01-product-guest');

      // ── When: «Добавить в корзину» (гость) ───────────────────────────
      await tester.tap(find.text('Добавить в корзину'));
      await tester.pump(const Duration(milliseconds: 300));

      await pumpSc01Until(
        tester,
        () =>
            cart!.isInCart(productId) &&
            cart.totalCount == 1 &&
            find.text('В корзине ›').evaluate().isNotEmpty,
        description: 'товар в корзине (UI: «В корзине ›», badge = 1)',
      );

      // Гостевая корзина на сервере: cookie guest_token + guest_carts/items.
      late Map<String, dynamic> guestState;
      await _waitForCondition(tester, () async {
        final token = _cookieValue(ApiSession.cookies, 'guest_token');
        if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(token)) return false;
        guestToken = token;
        final state = await helper.sc03State(
          userId: userId,
          guestToken: guestToken,
        );
        final ok =
            state['guest_cart_present'] == true &&
            _hasCartItem(state['guest_cart_items'], productId, 1);
        if (ok) guestState = state;
        return ok;
      }, description: 'гостевая корзина сохранена в БД (guest_cart_items)');
      expect(guestState['guest_cart_count'], 1);
      expect(guestState['user_cart_count'], 0);
      await sc01CaptureAndSend(shotKey, helper, 'sc03-02-guest-added');

      // ── When: открыть корзину (гость видит товар) ────────────────────
      final rootNav = appNavigatorKey.currentState;
      expect(rootNav, isNotNull);
      unawaited(
        rootNav!.push<void>(
          MaterialPageRoute<void>(builder: (_) => const CartScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await pumpSc01Until(
        tester,
        () =>
            find.byType(CartScreen).evaluate().isNotEmpty &&
            find
                .textContaining(productName, findRichText: true)
                .evaluate()
                .isNotEmpty,
        description: 'корзина гостя: товар на экране',
      );
      await sc01CaptureAndSend(shotKey, helper, 'sc03-03-cart-guest');

      // ── When: «К оформлению …» (гость) → экран входа ─────────────────
      final checkoutButton = find.textContaining('К оформлению');
      expect(checkoutButton, findsOneWidget);
      await tester.ensureVisible(checkoutButton);
      await tester.tap(checkoutButton);
      await tester.pump(const Duration(milliseconds: 400));
      await pumpSc01Until(
        tester,
        () => find.text('Вход в магазин').evaluate().isNotEmpty,
        description: 'экран входа после «К оформлению» (гость)',
      );
      await sc01CaptureAndSend(shotKey, helper, 'sc03-04-login-screen');

      // ── When: вход по email → «Продолжить» → OTP ─────────────────────
      await tester.tap(find.text('Почта'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField).first, email);
      await tester.pump(const Duration(milliseconds: 200));
      await _unfocus(tester);
      await sc01CaptureAndSend(shotKey, helper, 'sc03-05-email-filled');

      await tester.tap(find.text('Продолжить'));
      await tester.pump(const Duration(milliseconds: 300));
      await pumpSc01Until(
        tester,
        () =>
            find.text('Подтверждение').evaluate().isNotEmpty &&
            find.text('Подтвердить код').evaluate().isNotEmpty,
        description: 'экран OTP: «Подтвердить код»',
      );
      await sc01CaptureAndSend(shotKey, helper, 'sc03-06-otp-step');

      // OTP из БД (TESTING: реальная почта не уходит).
      var otp = <String, dynamic>{'found': false};
      final otpDeadline = DateTime.now().add(const Duration(seconds: 15));
      while (DateTime.now().isBefore(otpDeadline)) {
        otp = await helper.otpLogin(userId);
        if (otp['found'] == true) break;
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
      expect(otp['found'], isTrue, reason: 'OTP входа не найден в БД');
      final code = otp['code'] as String;
      expect(RegExp(r'^\d{6}$').hasMatch(code), isTrue);
      expect(otp['type'], 'login');

      final otpFields = find.descendant(
        of: find.byType(OtpScreen),
        matching: find.byType(TextField),
      );
      expect(otpFields, findsNWidgets(6));
      for (var i = 0; i < 6; i++) {
        await tester.enterText(otpFields.at(i), code[i]);
        await tester.pump(const Duration(milliseconds: 80));
      }
      await _unfocus(tester);
      await sc01CaptureAndSend(shotKey, helper, 'sc03-07-otp-entered');

      final confirmButton = find.text('Подтвердить код');
      await tester.ensureVisible(confirmButton);
      await tester.tap(confirmButton);
      await tester.pump(const Duration(milliseconds: 300));

      // ── Then: вход выполнен, корзина синхронизирована (guest→user) ───
      await pumpSc01Until(
        tester,
        () =>
            auth!.isLoggedIn &&
            auth.user.id == userId &&
            find.byType(CartScreen).evaluate().isEmpty,
        description: 'вход выполнен, возврат на корневой экран',
      );

      // Синхронизация корзины: POST /api/cart/sync → loadFullCart → clearLocal.
      late Map<String, dynamic> dbState;
      await _waitForCondition(tester, () async {
        final state = await helper.sc03State(
          userId: userId,
          guestToken: guestToken,
        );
        final ok =
            state['user_cart_count'] == 1 &&
            _hasCartItem(state['user_cart_items'], productId, 1) &&
            state['guest_cart_present'] == false &&
            state['guest_cart_count'] == 0 &&
            cart!.totalCount == 1 &&
            cart.isFullyLoaded;
        if (ok) dbState = state;
        return ok;
      }, description: 'корзина синхронизирована: user cart=1, guest cart пуст');
      expect(dbState['otp_count'], 0);
      expect(cart.totalCount, 1);
      expect(cart.isInCart(productId), isTrue);
      expect(cart.getQuantity(productId), 1);

      final remember = _cookieValue(ApiSession.cookies, 'remember_token');
      expect(remember, matches(RegExp(r'^[a-f0-9]{64}$')));

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString('guest_cart_items'),
        isNull,
        reason: 'локальная гостевая корзина очищена после sync',
      );

      // API-уровень: GET /api/cart/items как авторизованный пользователь.
      final plain = http.Client();
      late Map<String, dynamic> apiJson;
      try {
        final response = await plain
            .get(
              Uri.parse('$baseUrl/api/cart/items'),
              headers: <String, String>{
                'Cookie': ApiSession.cookies ?? '',
                'Accept': 'application/json',
                'User-Agent': 'BeautyRosha/1.1.46 (Dart)',
              },
            )
            .timeout(const Duration(seconds: 20));
        expect(response.statusCode, 200);
        apiJson = jsonDecode(response.body) as Map<String, dynamic>;
      } finally {
        plain.close();
      }
      expect(apiJson['success'], isTrue);
      final apiData = apiJson['data'] as Map<String, dynamic>;
      expect(apiData['is_authenticated'], isTrue);
      expect(_hasCartItem(apiData['items'], productId, 1), isTrue);

      // ── Then: открыть корзину как пользователь — товар на месте ──────
      unawaited(
        rootNav.push<void>(
          MaterialPageRoute<void>(builder: (_) => const CartScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await pumpSc01Until(
        tester,
        () =>
            find.byType(CartScreen).evaluate().isNotEmpty &&
            find
                .textContaining(productName, findRichText: true)
                .evaluate()
                .isNotEmpty,
        description: 'корзина пользователя: тот же товар на экране',
      );
      expect(
        find.textContaining(productName, findRichText: true),
        findsWidgets,
      );
      expect(cart.totalCount, 1);
      await sc01CaptureAndSend(shotKey, helper, 'sc03-08-cart-logged-in');
    } finally {
      if (appPumped) {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      }
      SmartImageLoader.loadOverride = null;
      ApiSession.reset();
      ApiService.stopHealthCheck();
      ApiService.resetClient();
      ApiService.clearCache();
      ApiService.resetCookiesLoading();
      cart?.dispose();
      auth?.dispose();
      if (userId > 0) {
        try {
          await helper.sc03Cleanup(
            userId: userId,
            email: email,
            guestToken: guestToken,
            productId: productId,
          );
        } on Object catch (e) {
          sc01Log('SC-03 cleanup failed for user_id=$userId: $e');
        }
      }
      helper.close();
    }
  }, skip: guardError != null);
}
