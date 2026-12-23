import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/banner_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/menu_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/providers/profile_refresh_provider.dart';
import 'package:beauty_rosha/providers/rateable_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/providers/support_badge_provider.dart';
import 'package:beauty_rosha/providers/waitlist_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

export 'fakes.dart';

/// Прод-тема приложения (ThemeExtension AppColors) — как в main.dart.
/// Виджеты читают context.colors.* через Theme.of(context).extension-AppColors-!,
/// без этой темы — Null check operator used on a null value (skeleton_box.dart:60).
ThemeData testTheme({AppColors colors = AppColors.light}) {
  return ThemeData(
    useMaterial3: true,
    extensions: <ThemeExtension<AppColors>>[colors],
  );
}

/// Обёртка как прод: MaterialApp + AppColors-тема + Scaffold.
/// Использование: await tester.pumpWidget(pumpApp(const MyWidget()));
Widget pumpApp(Widget child, {AppColors colors = AppColors.light}) {
  return MaterialApp(
    theme: testTheme(colors: colors),
    home: Scaffold(body: child),
  );
}

/// CatalogScreen: реальный CatalogProvider + фейки остальных.
Widget pumpCatalog(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CatalogProvider>(create: (_) => CatalogProvider()),
      ChangeNotifierProvider<SearchProvider>.value(value: FakeSearch()),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<FavoriteBrandsProvider>.value(
        value: FakeFavoriteBrands(),
      ),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<CityProvider>.value(value: FakeCity()),
      ChangeNotifierProvider<HomeRecommendationProvider>(
        create: (_) => HomeRecommendationProvider(),
      ),
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
      ChangeNotifierProvider<SupportBadgeProvider>.value(
        value: FakeSupportBadge(),
      ),
      ChangeNotifierProvider<NotificationProvider>.value(
        value: FakeNotification(),
      ),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
    ],
    child: pumpApp(child),
  );
}

/// ProfileScreen: фейки всех провайдеров (без сети/prefs).
Widget pumpProfile(Widget child, {AuthProvider? auth}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth ?? FakeAuth(isLoggedIn: true),
      ),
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
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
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
    child: pumpApp(child),
  );
}

/// ProductCard: auth/wishlist/cart/currency/bonus/rateable фейки.
Widget pumpProductCard(
  Widget child, {
  FakeAuth? auth,
  FakeWishlist? wishlist,
  FakeCart? cart,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth ?? FakeAuth(isLoggedIn: true),
      ),
      ChangeNotifierProvider<WishlistProvider>.value(
        value: wishlist ?? FakeWishlist(),
      ),
      ChangeNotifierProvider<CartProvider>.value(value: cart ?? FakeCart(0)),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
    ],
    child: pumpApp(child),
  );
}

/// CartScreen: cart/city/currency/auth/wishlist фейки.
Widget pumpCartScreen(Widget child, {FakeCart? cart, FakeCity? city}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CartProvider>.value(value: cart ?? FakeCart(0)),
      ChangeNotifierProvider<CityProvider>.value(value: city ?? FakeCity()),
      ChangeNotifierProvider<AuthProvider>.value(
        value: FakeAuth(isLoggedIn: true),
      ),
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
    ],
    child: pumpApp(child),
  );
}

/// CheckoutScreen: cart/checkout/city/currency/auth/wishlist фейки.
Widget pumpCheckout(
  Widget child, {
  FakeCart? cart,
  FakeCheckout? checkout,
  FakeCity? city,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CartProvider>.value(value: cart ?? FakeCart(0)),
      ChangeNotifierProvider<CheckoutProvider>.value(
        value: checkout ?? FakeCheckout(),
      ),
      ChangeNotifierProvider<CityProvider>.value(value: city ?? FakeCity()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<AuthProvider>.value(
        value: FakeAuth(isLoggedIn: true),
      ),
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
      ChangeNotifierProvider<OrderRefreshProvider>.value(
        value: FakeOrderRefresh(),
      ),
    ],
    child: pumpApp(child),
  );
}

/// OrdersScreen: orderRefresh фейк.
Widget pumpOrders(Widget child, {FakeOrderRefresh? orderRefresh}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<OrderRefreshProvider>.value(
        value: orderRefresh ?? FakeOrderRefresh(),
      ),
    ],
    child: pumpApp(child),
  );
}

/// LoginScreen: auth фейк (без сети/prefs).
Widget pumpLogin(Widget child, {FakeAuth? auth}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth ?? FakeAuth()),
    ],
    child: pumpApp(child),
  );
}

/// OtpScreen: auth фейк (проверка setLoggedIn).
Widget pumpOtp(Widget child, {FakeAuth? auth}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth ?? FakeAuth()),
    ],
    child: pumpApp(child),
  );
}

/// RegisterScreen: AuthProvider (нужен для перехода на OtpScreen).
Widget pumpRegister(Widget child, {FakeAuth? auth}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth ?? FakeAuth()),
    ],
    child: pumpApp(child),
  );
}

/// OrderSummaryBlock: cart/currency/checkout фейки.
Widget pumpSummary(Widget child, {FakeCart? cart, FakeCheckout? checkout}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CartProvider>.value(value: cart ?? FakeCart(0)),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<CheckoutProvider>.value(
        value: checkout ?? FakeCheckout(),
      ),
    ],
    child: pumpApp(child),
  );
}

/// OrderItemsBlock: cart фейк.
Widget pumpOrderItems(Widget child, {FakeCart? cart}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CartProvider>.value(value: cart ?? FakeCart(0)),
    ],
    child: pumpApp(child),
  );
}

/// DeliveryMethodSelector: checkout/city фейки.
Widget pumpDelivery(Widget child, {FakeCheckout? checkout, FakeCity? city}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CheckoutProvider>.value(
        value: checkout ?? FakeCheckout(),
      ),
      ChangeNotifierProvider<CityProvider>.value(value: city ?? FakeCity()),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
    ],
    child: pumpApp(child),
  );
}

/// BonusBlock: auth/cart/checkout/currency фейки.
Widget pumpBonus(
  Widget child, {
  FakeAuth? auth,
  FakeCart? cart,
  FakeCheckout? checkout,
  FakeBonus? bonus,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth ?? FakeAuth(isLoggedIn: true),
      ),
      ChangeNotifierProvider<CartProvider>.value(value: cart ?? FakeCart(0)),
      ChangeNotifierProvider<CheckoutProvider>.value(
        value: checkout ?? FakeCheckout(),
      ),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<BonusProvider>.value(value: bonus ?? FakeBonus()),
    ],
    child: pumpApp(child),
  );
}

/// CourierDeliveryForm: checkout/cart/city фейки.
Widget pumpCourier(Widget child, {FakeCheckout? checkout, FakeCart? cart}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CheckoutProvider>.value(
        value: checkout ?? FakeCheckout(),
      ),
      ChangeNotifierProvider<CartProvider>.value(value: cart ?? FakeCart(0)),
      ChangeNotifierProvider<CityProvider>.value(value: FakeCity()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
    ],
    child: pumpApp(child),
  );
}

/// SecurityScreen: только pumpApp + auth (нет провайдеров в build).
Widget pumpSecurity(Widget child, {FakeAuth? auth}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth ?? FakeAuth(isLoggedIn: true),
      ),
    ],
    child: pumpApp(child),
  );
}

/// WishlistScreen: wishlist/cart/auth/currency фейки.
Widget pumpWishlist(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
    ],
    child: pumpApp(child),
  );
}

/// WaitlistScreen: waitlist/cart/auth/currency фейки.
Widget pumpWaitlist(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<WaitlistProvider>.value(value: FakeWaitlist()),
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
    ],
    child: pumpApp(child),
  );
}

/// PurchasesScreen: cart/auth/currency/wishlist/bonus фейки.
Widget pumpPurchases(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
    ],
    child: pumpApp(child),
  );
}

/// ReviewsScreen: cart/auth/currency/wishlist/bonus фейки.
Widget pumpReviews(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
    ],
    child: pumpApp(child),
  );
}

/// FavoriteBrandsScreen: favoriteBrands фейк.
Widget pumpFavoriteBrands(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<FavoriteBrandsProvider>.value(
        value: FakeFavoriteBrands(),
      ),
    ],
    child: pumpApp(child),
  );
}

/// ViewedProductsScreen: wishlist/cart/auth/currency фейки.
Widget pumpViewed(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
    ],
    child: pumpApp(child),
  );
}

/// SupportScreen: supportBadge/menu/auth фейки.
Widget pumpSupport(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SupportBadgeProvider>.value(
        value: FakeSupportBadge(),
      ),
      ChangeNotifierProvider<MenuProvider>.value(value: FakeMenu()),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
    ],
    child: pumpApp(child),
  );
}

/// OfflinePurchasesScreen: cart/auth/currency фейки.
Widget pumpOffline(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
    ],
    child: pumpApp(child),
  );
}

/// EmailInputScreen: auth фейк.
Widget pumpEmail(Widget child, {FakeAuth? auth}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth ?? FakeAuth()),
    ],
    child: pumpApp(child),
  );
}

/// PinLoginScreen: auth фейк.
Widget pumpPin(Widget child, {FakeAuth? auth}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth ?? FakeAuth()),
    ],
    child: pumpApp(child),
  );
}

/// StoreMapScreen: city фейк (flutter_map — без провайдеров обычно).
Widget pumpStoreMap(Widget child) {
  return MultiProvider(
    providers: [ChangeNotifierProvider<CityProvider>.value(value: FakeCity())],
    child: pumpApp(child),
  );
}

/// ThankYouScreen: все провайдеры (AppHeader + upsells ProductCard).
Widget pumpThankYou(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<CityProvider>.value(value: FakeCity()),
      ChangeNotifierProvider<NotificationProvider>.value(
        value: FakeNotification(),
      ),
      ChangeNotifierProvider<SupportBadgeProvider>.value(
        value: FakeSupportBadge(),
      ),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
    ],
    child: pumpApp(child),
  );
}

/// CountrySelectScreen: без провайдеров (Stateless).
Widget pumpCountrySelect(Widget child) => pumpApp(child);

/// CallVerificationScreen: auth фейк.
Widget pumpCallVerification(Widget child, {FakeAuth? auth}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth ?? FakeAuth()),
    ],
    child: pumpApp(child),
  );
}

/// ProductReviewsScreen: auth/currency/rateable фейки.
Widget pumpProductReviews(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
    ],
    child: pumpApp(child),
  );
}

/// ProductQuestionsScreen: auth фейк.
Widget pumpProductQuestions(Widget child) {
  return MultiProvider(
    providers: [ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth())],
    child: pumpApp(child),
  );
}

/// UpdateRequiredScreen: без провайдеров.
Widget pumpUpdateRequired(Widget child) => pumpApp(child);

/// ServiceScreen: auth/currency/city/support/notification/wishlist фейки.
Widget pumpService(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<CityProvider>.value(value: FakeCity()),
      ChangeNotifierProvider<SupportBadgeProvider>.value(
        value: FakeSupportBadge(),
      ),
      ChangeNotifierProvider<NotificationProvider>.value(
        value: FakeNotification(),
      ),
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
    ],
    child: pumpApp(child),
  );
}

/// HomeScreen: rec/banner/cart/wishlist/auth/currency/city фейки.
Widget pumpHome(Widget child, {FakeHomeRec? rec, FakeBanner? banner}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<HomeRecommendationProvider>.value(
        value: rec ?? FakeHomeRec(),
      ),
      ChangeNotifierProvider<BannerProvider>.value(
        value: banner ?? FakeBanner(),
      ),
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
      ChangeNotifierProvider<CityProvider>.value(value: FakeCity()),
      ChangeNotifierProvider<NotificationProvider>.value(
        value: FakeNotification(),
      ),
      ChangeNotifierProvider<SupportBadgeProvider>.value(
        value: FakeSupportBadge(),
      ),
    ],
    child: pumpApp(child),
  );
}

/// PickupMapScreen: city/cart/checkout/currency/auth фейки.
Widget pumpPickupMap(Widget child, {FakeCity? city}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CityProvider>.value(value: city ?? FakeCity()),
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<CheckoutProvider>.value(value: FakeCheckout()),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
    ],
    child: pumpApp(child),
  );
}

/// FilterScreen: только pumpApp (локальное состояние).
Widget _filtersProviders(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<FavoriteBrandsProvider>.value(
        value: FakeFavoriteBrands(),
      ),
    ],
    child: pumpApp(child),
  );
}

Widget pumpFilter(Widget child) => _filtersProviders(child);

/// BrandFilterScreen.
Widget pumpBrandFilter(Widget child) => _filtersProviders(child);

/// ColorFilterScreen.
Widget pumpColorFilter(Widget child) => _filtersProviders(child);

/// PhotoViewScreen.
Widget pumpPhotoView(Widget child) => pumpApp(child);

/// MainShell: все провайдеры (вкладки/навигация).
Widget pumpMainShell(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: FakeAuth()),
      ChangeNotifierProvider<CartProvider>.value(value: FakeCart(0)),
      ChangeNotifierProvider<MenuProvider>.value(value: FakeMenu()),
      ChangeNotifierProvider<HomeRecommendationProvider>.value(
        value: FakeHomeRec(),
      ),
      ChangeNotifierProvider<BannerProvider>.value(value: FakeBanner()),
      ChangeNotifierProvider<NotificationProvider>.value(
        value: FakeNotification(),
      ),
      ChangeNotifierProvider<WishlistProvider>.value(value: FakeWishlist()),
      ChangeNotifierProvider<FavoriteBrandsProvider>.value(
        value: FakeFavoriteBrands(),
      ),
      ChangeNotifierProvider<CurrencyProvider>.value(
        value: FakeCurrency('RUB', 1),
      ),
      ChangeNotifierProvider<BonusProvider>.value(value: FakeBonus()),
      ChangeNotifierProvider<CityProvider>.value(value: FakeCity()),
      ChangeNotifierProvider<SupportBadgeProvider>.value(
        value: FakeSupportBadge(),
      ),
      ChangeNotifierProvider<RateableProvider>.value(value: FakeRateable()),
      ChangeNotifierProvider<OrderRefreshProvider>.value(
        value: FakeOrderRefresh(),
      ),
      ChangeNotifierProvider<CheckoutProvider>.value(value: FakeCheckout()),
    ],
    child: pumpApp(child),
  );
}
