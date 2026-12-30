// integration_test/sc_01_email_change_test.dart
//
// SC-01 (Flutter): смена email через OTP — реальный UI + реальный API
// тестового стенда (TESTING=true, БД commonu1_test, без реальных писем).
//
// Сценарий «как пользователь»:
//   Given: авторизованный пользователь (remember_token) со старым email;
//   When:  профиль → «Данные и настройки» → тап по email →
//          новый email → «Отправить код» → 6-значный код из БД
//          (otp_codes, только тестовая БД) → «Подтвердить»;
//   Then:  UI показывает новый email (шит закрыт), users.email = new@…,
//          email_verified_at заполнен, auth_tokens удалены,
//          newsletter_subscribers.email = new@…, письмо на старый адрес
//          (в TESTING — skip SMTP + лог), OTP на новый адрес;
//          старый токен не работает (API 401, /profile → 302 /).
//
// ВАЖНО: тест МЕНЯЕТ email и пишет в БД — только тестовый стенд!
// Гварды: E2E_SC01_ALLOW=1 + E2E_BASE_URL (не прод-хост) + helper URL.
//
// Запуск (Mac, iOS-симулятор):
//   1) на Beget поднять стенд + пробросить порт (или Mac-туннель):
//      SC01_LOCAL_TEST=1 SC01_MAIL_LOG=/tmp/sc01_mail.log \
//        php8.5 -S 127.0.0.1:18099 -t . tests/e2e/router.testing.php
//   2) на Mac запустить host-bridge (ssh beget -> sc01-db.php):
//      dart run tool/sc01_helper_server.dart
//   3) на Mac:
//      flutter test integration_test/sc_01_email_change_test.dart \
//        -d <iOS simulator id> \
//        --dart-define=E2E_SC01_ALLOW=1 \
//        --dart-define=E2E_BASE_URL=http://127.0.0.1:18099 \
//        --dart-define=E2E_SC01_HELPER_URL=http://127.0.0.1:8098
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
import 'package:beauty_rosha/providers/user_provider.dart';
import 'package:beauty_rosha/providers/waitlist_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/profile/profile_screen.dart';
import 'package:beauty_rosha/screens/profile/settings_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers/fakes.dart';
import 'helpers.dart';

/// Собирает приложение для SC-01: реальные AuthProvider/UserProvider +
/// реальный HTTP-транспорт (Sc01StandClient), остальные провайдеры — фейки
/// (этот сценарий их не проверяет).
Widget _buildSc01App({
  required AuthProvider auth,
  required UserProvider user,
  required GlobalKey shotKey,
}) {
  return RepaintBoundary(
    key: shotKey,
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<UserProvider>.value(value: user),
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
        home: const ProfileScreen(),
      ),
    ),
  );
}

Future<void> _unfocus(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final guardError = sc01GuardError();

  testWidgets('SC-01: профиль → настройки → смена email через OTP', (
    tester,
  ) async {
    const baseUrl = kE2eBaseUrl;
    final helper = Sc01HelperClient(baseUrl: kSc01HelperUrl);
    final runId =
        '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-'
        '${DateTime.now().microsecond % 1000}';
    final oldEmail = 'sc01-$runId-old@example.test';
    final newEmail = 'sc01-$runId-new@example.test';

    var userId = 0;
    var appPumped = false;
    try {
      // Given: тестовый пользователь в commonu1_test (seed + cleanup).
      final seeded = await helper.seed(oldEmail: oldEmail, newEmail: newEmail);
      userId = (seeded['user_id'] as num).toInt();
      final oldToken = seeded['token'] as String;
      final phone = (seeded['phone'] as String?) ?? '';
      expect(userId, greaterThan(0));
      expect(oldToken, hasLength(64));

      // Сессия приложения = remember_token из seed (как после логина).
      SharedPreferences.setMockInitialValues(<String, Object>{
        'remember_token': oldToken,
        'saved_cookies': 'remember_token=$oldToken',
        'userId': userId,
        'isLoggedIn': true,
        'userName': 'SC-01 User',
        'userEmail': oldEmail,
        'userPhone': phone,
      });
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
      expect(auth.user.email, oldEmail);

      final user = UserProvider();
      await user.hydrateFromCache();
      expect(user.email, oldEmail);

      final shotKey = GlobalKey();
      await tester.pumpWidget(
        _buildSc01App(auth: auth, user: user, shotKey: shotKey),
      );
      appPumped = true;

      // When: профиль → «Данные и настройки».
      await pumpSc01Until(
        tester,
        () => find.text('Данные и настройки').evaluate().isNotEmpty,
        description: 'профиль: хедер «Данные и настройки»',
      );
      await sc01CaptureAndSend(shotKey, helper, '01-profile');

      await tester.tap(find.text('Данные и настройки'));
      await tester.pump(const Duration(milliseconds: 400));
      await pumpSc01Until(
        tester,
        () =>
            find.byType(SettingsScreen).evaluate().isNotEmpty &&
            find.text(oldEmail).evaluate().isNotEmpty,
        description: 'настройки: старый email в карточке профиля',
      );
      await sc01CaptureAndSend(shotKey, helper, '02-settings');

      // When: тап по email → шит «Изменение email».
      await tester.tap(find.text(oldEmail));
      await tester.pump(const Duration(milliseconds: 400));
      await pumpSc01Until(
        tester,
        () => find.text('Изменение email').evaluate().isNotEmpty,
        description: 'шит «Изменение email»',
      );
      expect(find.text('Текущий: $oldEmail'), findsOneWidget);

      // Новый email → «Отправить код».
      await tester.enterText(find.byType(TextField).first, newEmail);
      await tester.pump(const Duration(milliseconds: 200));
      await _unfocus(tester);
      await sc01CaptureAndSend(shotKey, helper, '03-form-filled');

      final sendButton = find.text('Отправить код');
      await tester.ensureVisible(sendButton);
      await tester.tap(sendButton);
      await tester.pump(const Duration(milliseconds: 300));
      await pumpSc01Until(
        tester,
        () =>
            find.text('Введите код подтверждения').evaluate().isNotEmpty &&
            find.text('Подтвердить').evaluate().isNotEmpty,
        description: 'шаг 2: поле кода и кнопка «Подтвердить»',
      );
      await sc01CaptureAndSend(shotKey, helper, '04-code-sent');

      // OTP из БД (TESTING: реальная почта не уходит).
      var otp = <String, dynamic>{'found': false};
      final otpDeadline = DateTime.now().add(const Duration(seconds: 15));
      while (DateTime.now().isBefore(otpDeadline)) {
        otp = await helper.otp(userId);
        if (otp['found'] == true) break;
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
      expect(otp['found'], isTrue, reason: 'OTP email_change не найден в БД');
      final code = otp['code'] as String;
      expect(RegExp(r'^\d{6}$').hasMatch(code), isTrue);
      expect(otp['new_email'], newEmail);
      expect(otp['attempts'], 0);

      // Письмо с кодом на новый адрес (в TESTING — skip SMTP + лог).
      final logNew = await helper.mailLog(newEmail);
      expect(logNew['enabled'], isTrue);
      expect(
        hasSc01MailTo(logNew['entries'] as List<dynamic>, newEmail),
        isTrue,
        reason: 'OTP-письмо на новый адрес (TESTING skip)',
      );

      // Ввод кода → «Подтвердить».
      await tester.enterText(find.byType(TextField).last, code);
      await tester.pump(const Duration(milliseconds: 200));
      await _unfocus(tester);
      await sc01CaptureAndSend(shotKey, helper, '05-code-entered');

      final confirmButton = find.text('Подтвердить');
      await tester.ensureVisible(confirmButton);
      await tester.tap(confirmButton);
      await tester.pump(const Duration(milliseconds: 300));

      // Then: UI показывает успех — шит закрыт, новый email в настройках.
      await pumpSc01Until(
        tester,
        () =>
            find.text('Изменение email').evaluate().isEmpty &&
            find.text(newEmail).evaluate().isNotEmpty,
        description: 'UI: шит закрыт, новый email в настройках',
      );
      expect(find.text('Изменение email'), findsNothing);
      expect(find.text(newEmail), findsOneWidget);
      await sc01CaptureAndSend(shotKey, helper, '06-success');

      // Then: состояние БД.
      final state = await helper.state(userId, oldToken);
      final stateUser = state['user'] as Map<String, dynamic>;
      final newsletter = state['newsletter'] as Map<String, dynamic>;
      expect(stateUser['email'], newEmail);
      expect(
        (stateUser['email_verified_at'] as String?)?.isNotEmpty,
        isTrue,
        reason: 'email_verified_at должен быть заполнен',
      );
      expect(newsletter['email'], newEmail);
      expect(state['auth_tokens_total'], 0);
      expect(state['auth_tokens_with_seed_token'], 0);
      expect(state['otp_count'], 0);

      // Письмо-уведомление на СТАРЫЙ адрес (в TESTING — факт вызова).
      final logOld = await helper.mailLog(oldEmail);
      expect(logOld['enabled'], isTrue);
      expect(
        hasSc01MailTo(
          logOld['entries'] as List<dynamic>,
          oldEmail,
          requireSubject: true,
        ),
        isTrue,
        reason: 'письмо на старый адрес (TESTING skip)',
      );

      // Then: старый токен инвалидирован.
      final plain = http.Client();
      try {
        final bearer = await plain.get(
          Uri.parse('$baseUrl/api/user/info'),
          headers: <String, String>{
            'Authorization': 'Bearer $oldToken',
            'Accept': 'application/json',
          },
        );
        expect(bearer.statusCode, 401);
        final bearerJson = jsonDecode(bearer.body) as Map<String, dynamic>;
        expect(bearerJson['success'], isFalse);

        final profileRequest =
            http.Request('GET', Uri.parse('$baseUrl/profile'))
              ..followRedirects = false
              ..headers['Cookie'] = 'remember_token=$oldToken';
        final profileResponse = await plain.send(profileRequest);
        await profileResponse.stream.drain<void>();
        expect(profileResponse.statusCode, 302);
        expect(profileResponse.headers['location'], '/');

        final cookieApi = await plain.get(
          Uri.parse('$baseUrl/api/user/info'),
          headers: <String, String>{
            'Cookie': 'remember_token=$oldToken',
            'Accept': 'application/json',
          },
        );
        expect(cookieApi.statusCode, 401);
        final cookieJson = jsonDecode(cookieApi.body) as Map<String, dynamic>;
        expect(cookieJson['success'], isFalse);
      } finally {
        plain.close();
      }
    } finally {
      if (appPumped) {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      }
      ApiService.stopHealthCheck();
      ApiService.resetClient();
      ApiService.clearCache();
      ApiService.resetCookiesLoading();
      if (userId > 0) {
        try {
          await helper.cleanup(
            userId: userId,
            oldEmail: oldEmail,
            newEmail: newEmail,
          );
        } on Object catch (e) {
          sc01Log('SC-01 cleanup failed for user_id=$userId: $e');
        }
      }
      helper.close();
    }
  }, skip: guardError != null);
}
