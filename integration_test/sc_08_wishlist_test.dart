// integration_test/sc_08_wishlist_test.dart
//
// SC-08 (Flutter): избранное (wishlist) — реальный UI + реальный API
// тестового стенда (TESTING=true, БД commonu1_test).
//
// Сценарий «как пользователь»:
//   Given: авторизованный пользователь (remember_token) + активный товар
//          в commonu1_test (wishlist пуст, count=0);
//   When:  карточка товара → сердечко в шапке (outline → filled) →
//          экран «Избранное» (1 товар, карточка товара с filled-сердечком) →
//          удалить сердечком на карточке → «Назад» на карточку товара →
//          снова «Избранное»;
//   Then:  после добавления сердце filled, WishlistProvider.count=1,
//          БД wishlist: in_wishlist=true, rows_total=1, active_count=1;
//          на экране «Избранное» — «1 товар» и карточка товара;
//          после удаления WishlistProvider.count=0, сердце outline,
//          БД: in_wishlist=false, rows_total=0; повторное открытие
//          «Избранное» показывает пустое состояние «В избранном пока ничего
//          нет» (0 товаров).
//
// ВАЖНО: тест пишет в БД — только тестовый стенд!
// Гварды: E2E_SC08_ALLOW=1 + E2E_BASE_URL (не прод-хост) + helper URL.
//
// Запуск (Mac, iOS-симулятор):
//   1) на Beget поднять стенд:
//      SC01_LOCAL_TEST=1 SC01_MAIL_LOG=/tmp/sc01_mail.log \
//        php8.5 -S 127.0.0.1:18555 -t . tests/e2e/router.testing.php
//   2) на Mac пробросить порт: ssh -N -L 127.0.0.1:18099:127.0.0.1:18555 beget
//   3) на Mac запустить host-bridge:
//      dart run tool/sc01_helper_server.dart
//   4) на Mac:
//      flutter test integration_test/sc_08_wishlist_test.dart \
//        -d <iOS simulator id> \
//        --dart-define=E2E_SC08_ALLOW=1 \
//        --dart-define=E2E_BASE_URL=http://127.0.0.1:18099 \
//        --dart-define=E2E_SC01_HELPER_URL=http://127.0.0.1:8098
import 'dart:async';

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
import 'package:beauty_rosha/providers/user_provider.dart';
import 'package:beauty_rosha/providers/waitlist_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/screens/profile/wishlist_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/product/product_detail_app_bar.dart';
import 'package:beauty_rosha/widgets/product_card_painters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers/fakes.dart';
import 'helpers.dart';

/// Собирает приложение для SC-08: реальные AuthProvider/WishlistProvider +
/// реальный HTTP-транспорт (Sc01StandClient), остальные провайдеры — фейки.
Widget _buildSc08App({
  required AuthProvider auth,
  required WishlistProvider wishlist,
  required String slug,
  required GlobalKey shotKey,
}) {
  return RepaintBoundary(
    key: shotKey,
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<WishlistProvider>.value(value: wishlist),
        ChangeNotifierProvider<UserProvider>(create: (_) => UserProvider()),
        ChangeNotifierProvider<CurrencyProvider>.value(
          value: FakeCurrency('RUB', 1),
        ),
        ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
        ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
        ChangeNotifierProvider<FavoriteBrandsProvider>.value(
          value: FakeFavoriteBrands(),
        ),
        ChangeNotifierProvider<NotificationProvider>.value(
          value: FakeNotification(),
        ),
        ChangeNotifierProvider<SupportBadgeProvider>.value(
          value: FakeSupportBadge(),
        ),
        ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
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

bool _hasHeartPainter(WidgetTester tester, Finder heart, Type painterType) {
  final customPaints = tester.widgetList<CustomPaint>(
    find.descendant(of: heart, matching: find.byType(CustomPaint)),
  );
  return customPaints.any((cp) => cp.painter.runtimeType == painterType);
}

Future<void> _waitForDbState(
  Sc01HelperClient helper,
  int userId,
  int productId,
  bool Function(Map<String, dynamic> state) predicate, {
  required String description,
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  Map<String, dynamic>? last;
  while (DateTime.now().isBefore(deadline)) {
    last = await helper.sc08State(userId: userId, productId: productId);
    if (predicate(last)) return;
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
  fail('SC-08 timeout: $description (last=$last)');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final guardError = sc08GuardError();

  testWidgets(
    'SC-08: товар → избранное → экран «Избранное» → удаление → пусто',
    (tester) async {
      const baseUrl = kE2eBaseUrl;
      final helper = Sc01HelperClient(baseUrl: kSc01HelperUrl);
      final runId =
          '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-'
          '${DateTime.now().microsecond % 1000}';
      final email = 'sc08-$runId@example.test';
      final slug = 'sc08-$runId';

      var userId = 0;
      var productId = 0;
      var appPumped = false;

      try {
        // Given: тестовый пользователь + активный товар (wishlist пуст).
        final seeded = await helper.sc08Seed(email: email, slug: slug);
        userId = (seeded['user_id'] as num).toInt();
        productId = (seeded['product_id'] as num).toInt();
        final token = seeded['token'] as String;
        final phone = (seeded['phone'] as String?) ?? '';
        final productName = seeded['product_name'] as String;
        expect(userId, greaterThan(0));
        expect(productId, greaterThan(0));
        expect(token, hasLength(64));
        expect(productName, isNotEmpty);

        // Сессия приложения = remember_token из seed (как после логина).
        SharedPreferences.setMockInitialValues(<String, Object>{
          'remember_token': token,
          'saved_cookies': 'remember_token=$token',
          'userId': userId,
          'isLoggedIn': true,
          'userName': 'SC-08 User',
          'userEmail': email,
          'userPhone': phone,
        });
        SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
        ApiService.stopHealthCheck();
        ApiService.clearCache();
        ApiService.resetCookiesLoading();
        ApiService.client = Sc01StandClient(baseUrl);
        await ApiService.loadCookies();

        final auth = AuthProvider();
        await auth.checkAuth();
        expect(
          auth.isLoggedIn,
          isTrue,
          reason: 'seed-сессия должна авторизоваться на тестовом стенде',
        );
        expect(auth.user.email, email);

        final wishlist = WishlistProvider();
        await wishlist.loadCount();
        expect(wishlist.count, 0, reason: 'у нового пользователя 0 избранных');

        final initial = await helper.sc08State(
          userId: userId,
          productId: productId,
        );
        expect(initial['rows_total'], 0);
        expect(initial['in_wishlist'], isFalse);

        final shotKey = GlobalKey();
        await tester.pumpWidget(
          _buildSc08App(
            auth: auth,
            wishlist: wishlist,
            slug: slug,
            shotKey: shotKey,
          ),
        );
        appPumped = true;

        // ── Given: карточка товара, сердечко outline ────────────────────
        await pumpSc01Until(
          tester,
          () =>
              find.text('Добавить в корзину').evaluate().isNotEmpty &&
              find.text('Купить сейчас').evaluate().isNotEmpty &&
              find.byType(ProductDetailAppBar).evaluate().isNotEmpty,
          description: 'карточка товара загружена',
        );
        final appBar = find.byType(ProductDetailAppBar);
        final heartOutline = find.descendant(
          of: appBar,
          matching: find.byIcon(Icons.favorite_border),
        );
        final heartFilled = find.descendant(
          of: appBar,
          matching: find.byIcon(Icons.favorite),
        );
        expect(heartOutline, findsOneWidget);
        expect(heartFilled, findsNothing);
        expect(wishlist.isInWishlist(productId), isFalse);
        await helperShot(tester, shotKey, helper, 'sc08-01-product-initial');

        // When: тап по сердечку → POST /api/wishlist/add.
        await tester.tap(heartOutline);
        await tester.pump(const Duration(milliseconds: 200));
        await pumpSc01Until(
          tester,
          () =>
              wishlist.isInWishlist(productId) &&
              heartFilled.evaluate().isNotEmpty,
          description: 'сердце стало filled после добавления',
        );
        await _waitForDbState(
          helper,
          userId,
          productId,
          (s) => s['in_wishlist'] == true && s['rows_total'] == 1,
          description: 'БД: товар добавлен в wishlist',
        );

        // Then: count=1, БД active_count=1.
        expect(wishlist.count, 1);
        final addedState = await helper.sc08State(
          userId: userId,
          productId: productId,
        );
        expect(addedState['in_wishlist'], isTrue);
        expect(addedState['rows_total'], 1);
        expect(addedState['active_count'], 1);
        await helperShot(tester, shotKey, helper, 'sc08-02-product-added');

        // Когда: открываем экран «Избранное» (как из профиля).
        unawaited(
          appNavigatorKey.currentState!.push<void>(
            MaterialPageRoute<void>(builder: (_) => const WishlistScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await pumpSc01Until(
          tester,
          () =>
              find.byType(WishlistScreen).evaluate().isNotEmpty &&
              find.text('Избранное').evaluate().isNotEmpty &&
              find.text('1 товар').evaluate().isNotEmpty &&
              find
                  .byKey(ValueKey('pc_wishlist_$productId'))
                  .evaluate()
                  .isNotEmpty,
          description: 'экран «Избранное»: 1 товар и карточка товара',
        );
        final cardHeart = find.byKey(ValueKey('pc_wishlist_$productId'));
        expect(cardHeart, findsOneWidget);
        expect(
          _hasHeartPainter(tester, cardHeart, ProductCardHeartFilledPainter),
          isTrue,
          reason: 'сердечко на карточке избранного должно быть filled',
        );
        expect(
          find.descendant(
            of: find.byType(WishlistScreen),
            matching: find.textContaining(productName, findRichText: true),
          ),
          findsOneWidget,
        );
        await helperShot(tester, shotKey, helper, 'sc08-03-wishlist-screen');

        // When: удаляем товар сердечком на карточке → POST remove.
        await tester.tap(cardHeart);
        await tester.pump(const Duration(milliseconds: 200));
        await pumpSc01Until(
          tester,
          () => !wishlist.isInWishlist(productId) && wishlist.count == 0,
          description: 'сердце стало outline после удаления',
        );
        await _waitForDbState(
          helper,
          userId,
          productId,
          (s) => s['in_wishlist'] == false && s['rows_total'] == 0,
          description: 'БД: товар удалён из wishlist',
        );
        expect(
          _hasHeartPainter(tester, cardHeart, ProductCardHeartOutlinePainter),
          isTrue,
          reason: 'сердечко на карточке избранного должно стать outline',
        );
        final removedState = await helper.sc08State(
          userId: userId,
          productId: productId,
        );
        expect(removedState['rows_total'], 0);
        expect(removedState['in_wishlist'], isFalse);
        expect(removedState['active_count'], 0);
        // Серверный count тоже 0 (GET /api/wishlist/count).
        await wishlist.loadCount();
        expect(wishlist.count, 0);
        await helperShot(tester, shotKey, helper, 'sc08-04-wishlist-removed');

        // Then: назад на карточку товара — сердечко outline, count=0.
        appNavigatorKey.currentState!.pop();
        await tester.pump(const Duration(milliseconds: 400));
        await pumpSc01Until(
          tester,
          () =>
              find.byType(ProductDetailScreen).evaluate().isNotEmpty &&
              find
                  .descendant(
                    of: find.byType(ProductDetailAppBar),
                    matching: find.byIcon(Icons.favorite_border),
                  )
                  .evaluate()
                  .isNotEmpty,
          description: 'карточка товара: сердечко снова outline',
        );
        expect(
          find.descendant(
            of: find.byType(ProductDetailAppBar),
            matching: find.byIcon(Icons.favorite),
          ),
          findsNothing,
        );
        expect(wishlist.count, 0);
        await helperShot(tester, shotKey, helper, 'sc08-05-product-outline');

        // Then: повторное открытие «Избранное» — пустое состояние.
        unawaited(
          appNavigatorKey.currentState!.push<void>(
            MaterialPageRoute<void>(builder: (_) => const WishlistScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await pumpSc01Until(
          tester,
          () =>
              find.byType(WishlistScreen).evaluate().isNotEmpty &&
              find.text('В избранном пока ничего нет').evaluate().isNotEmpty &&
              find.text('0 товаров').evaluate().isNotEmpty,
          description: 'экран «Избранное»: пустое состояние (0 товаров)',
        );
        await helperShot(tester, shotKey, helper, 'sc08-06-wishlist-empty');
      } finally {
        if (appPumped) {
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        }
        ApiService.stopHealthCheck();
        ApiService.resetClient();
        ApiService.clearCache();
        ApiService.resetCookiesLoading();
        if (userId > 0 && productId > 0) {
          try {
            await helper.sc08Cleanup(userId: userId, productId: productId);
          } on Object catch (e) {
            sc01Log('SC-08 cleanup failed for user_id=$userId: $e');
          }
        }
        helper.close();
      }
    },
    skip: guardError != null,
  );
}

Future<void> helperShot(
  WidgetTester tester,
  GlobalKey shotKey,
  Sc01HelperClient helper,
  String name,
) async {
  await tester.pump(const Duration(milliseconds: 100));
  await sc01CaptureAndSend(shotKey, helper, name);
}
