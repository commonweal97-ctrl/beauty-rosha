// integration_test/sc_02_login_otp_test.dart
//
// SC-02 (Flutter): вход по OTP (телефон/email), включая login_email_fill —
// реальный UI + реальный API тестового стенда (TESTING=true, БД commonu1_test,
// без реальных писем).
//
// Сценарий А «вход по email»:
//   Given: пользователь с email в БД (гость);
//   When:  «Войти» → вкладка «Почта» → email → «Продолжить» →
//          «Подтверждение» (маска email) → 6-значный код из БД
//          (otp_codes.type='login') → «Подтвердить код»;
//   Then:  UI корня показывает «Вы вошли в аккаунт» + email, AuthProvider
//          isLoggedIn, SharedPreferences (remember_token/isLoggedIn/userEmail),
//          cookie remember_token, GET /api/auth/check → is_logged_in=true,
//          users.email_verified_at заполнен, auth_tokens = 1, otp_codes пуст,
//          письмо с кодом (в TESTING — skip SMTP + лог).
//
// Сценарий Б «login_email_fill»:
//   Given: пользователь с телефоном и email IS NULL;
//   When:  «Войти» → «Телефон» → 10 цифр → «Продолжить» →
//          «Укажите email» → email → «Продолжить» →
//          «Подтверждение» → код из БД (type='login_email_fill') →
//          «Подтвердить код»;
//   Then:  UI корня показывает email, users.email = указанный email,
//          email_verified_at заполнен, phone не изменён, auth_tokens = 1,
//          otp_codes пуст, письмо на указанный email (TESTING skip).
//
// ВАЖНО: тест пишет тестового пользователя в БД — только тестовый стенд!
// Гварды: E2E_SC02_ALLOW=1 + E2E_BASE_URL (не прод-хост) + helper URL.
//
// Запуск (Mac, iOS-симулятор):
//   1) на Beget поднять стенд:
//      SC01_LOCAL_TEST=1 SC01_MAIL_LOG=/tmp/sc01_mail.log \
//        php8.5 -S 127.0.0.1:18099 -t . tests/e2e/router.testing.php
//   2) на Mac пробросить порт: ssh -N -L 127.0.0.1:18099:127.0.0.1:18099 beget
//   3) на Mac запустить host-bridge:
//      dart run tool/sc01_helper_server.dart
//   4) на Mac:
//      flutter test integration_test/sc_02_login_otp_test.dart \
//        -d <iOS simulator id> \
//        --dart-define=E2E_SC02_ALLOW=1 \
//        --dart-define=E2E_BASE_URL=http://127.0.0.1:18099 \
//        --dart-define=E2E_SC01_HELPER_URL=http://127.0.0.1:8098
import 'dart:convert';

import 'package:beauty_rosha/core/app_theme.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/screens/auth/email_input_screen.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/auth/otp_screen.dart';
import 'package:beauty_rosha/services/api/api_session.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// Корень тестового приложения: гость видит «Войти», после входа — email.
class _Sc02Root extends StatelessWidget {
  const _Sc02Root({required this.auth});

  final AuthProvider auth;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: auth,
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: Center(
            child: auth.isLoggedIn
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 56,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Вы вошли в аккаунт',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        auth.user.email ?? '',
                        style: const TextStyle(fontSize: 16),
                      ),
                      Text(
                        'ID: ${auth.user.id}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  )
                : ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LoginScreen(),
                      ),
                    ),
                    child: const Text('Войти'),
                  ),
          ),
        ),
      ),
    );
  }
}

Widget _buildSc02App({required AuthProvider auth, required GlobalKey shotKey}) {
  return RepaintBoundary(
    key: shotKey,
    child: ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: _Sc02Root(auth: auth),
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

/// Чистая сессия приложения (prefs пустые) + транспорт на тестовый стенд.
Future<AuthProvider> _startFreshApp(
  WidgetTester tester,
  GlobalKey shotKey,
) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  ApiSession.reset();
  ApiService.stopHealthCheck();
  ApiService.clearCache();
  ApiService.resetCookiesLoading();
  ApiService.client = Sc01StandClient(kE2eBaseUrl);
  await ApiService.loadCookies();

  final auth = AuthProvider();
  await tester.pumpWidget(_buildSc02App(auth: auth, shotKey: shotKey));
  await pumpSc01Until(
    tester,
    () => find.text('Войти').evaluate().isNotEmpty,
    description: 'главная: кнопка «Войти»',
  );
  return auth;
}

/// «Войти» → экран входа.
Future<void> _openLogin(
  WidgetTester tester,
  GlobalKey shotKey,
  Sc01HelperClient helper,
  String shot,
) async {
  await tester.tap(find.text('Войти'));
  await tester.pump(const Duration(milliseconds: 300));
  await pumpSc01Until(
    tester,
    () => find.text('Вход в магазин').evaluate().isNotEmpty,
    description: 'экран входа',
  );
  await sc01CaptureAndSend(shotKey, helper, shot);
}

/// Ждёт появления OTP входа в БД и возвращает его запись.
Future<Map<String, dynamic>> _waitOtp(
  Sc01HelperClient helper,
  int userId,
) async {
  var otp = <String, dynamic>{'found': false};
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  while (DateTime.now().isBefore(deadline)) {
    otp = await helper.otpLogin(userId);
    if (otp['found'] == true) break;
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  return otp;
}

/// Ввод 6-значного кода в 6 ячеек OtpScreen.
Future<void> _enterCode(WidgetTester tester, String code) async {
  final fields = find.descendant(
    of: find.byType(OtpScreen),
    matching: find.byType(TextField),
  );
  expect(fields, findsNWidgets(6), reason: 'OtpScreen: 6 ячеек кода');
  for (var i = 0; i < 6; i++) {
    await tester.enterText(fields.at(i), code[i]);
    await tester.pump(const Duration(milliseconds: 80));
  }
  await _unfocus(tester);
}

/// Общие проверки «Then»: сессия (prefs, cookie, API), БД, письмо.
Future<void> _assertLoggedIn({
  required Sc01HelperClient helper,
  required AuthProvider auth,
  required int userId,
  required String email,
  required String phone,
  required String otpType,
  required String otpMailEmail,
}) async {
  expect(auth.isLoggedIn, isTrue);
  expect(auth.user.id, userId);
  expect(auth.user.email, email);

  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('remember_token') ?? '';
  expect(
    RegExp(r'^[a-f0-9]{64}$').hasMatch(token),
    isTrue,
    reason: 'remember_token в SharedPreferences',
  );
  expect(prefs.getBool('isLoggedIn'), isTrue);
  expect(prefs.getInt('userId'), userId);
  expect(prefs.getString('userEmail'), email);

  final cookie = _cookieValue(ApiSession.cookies, 'remember_token');
  expect(cookie, token, reason: 'cookie remember_token = prefs.remember_token');

  // API-уровень: GET /api/auth/check как авторизованный пользователь.
  final plain = http.Client();
  late Map<String, dynamic> checkJson;
  try {
    final response = await plain
        .get(
          Uri.parse('$kE2eBaseUrl/api/auth/check'),
          headers: <String, String>{
            'Cookie': ApiSession.cookies ?? '',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));
    expect(response.statusCode, 200);
    checkJson = jsonDecode(response.body) as Map<String, dynamic>;
  } finally {
    plain.close();
  }
  expect(checkJson['success'], isTrue);
  final checkData = checkJson['data'] as Map<String, dynamic>;
  expect(checkData['is_logged_in'], isTrue);
  expect(checkData['user_id'], userId);
  expect(checkData['user_email'], email);

  // Then: состояние БД.
  final state = await helper.stateLogin(userId, token);
  final stateUser = state['user'] as Map<String, dynamic>;
  expect(stateUser['email'], email);
  expect(
    (stateUser['email_verified_at'] as String?)?.isNotEmpty,
    isTrue,
    reason: 'email_verified_at должен быть заполнен после входа по OTP',
  );
  expect(stateUser['phone'], phone);
  expect(state['auth_tokens_total'], 1);
  expect(state['auth_tokens_with_seed_token'], 1);
  expect(state['otp_count'], 0);

  // Письмо с кодом (в TESTING реальная почта не уходит — skip + лог).
  final log = await helper.mailLog(otpMailEmail);
  expect(log['enabled'], isTrue);
  expect(
    hasSc01MailTo(log['entries'] as List<dynamic>, otpMailEmail),
    isTrue,
    reason: 'OTP-письмо ($otpType) на $otpMailEmail (TESTING skip)',
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final guardError = sc02GuardError();

  testWidgets('SC-02: вход по email через OTP', (tester) async {
    final helper = Sc01HelperClient(baseUrl: kSc01HelperUrl);
    final runId =
        '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-'
        '${DateTime.now().microsecond % 1000}';
    final email = 'sc02-$runId@example.test';

    var userId = 0;
    var appPumped = false;
    AuthProvider? auth;
    try {
      final seeded = await helper.seedLogin(email: email);
      userId = (seeded['user_id'] as num).toInt();
      final phone = seeded['phone'] as String;
      expect(userId, greaterThan(0));
      expect(seeded['email'], email);
      expect(RegExp(r'^\+7\d{10}$').hasMatch(phone), isTrue);

      final shotKey = GlobalKey();
      auth = await _startFreshApp(tester, shotKey);
      appPumped = true;
      await _openLogin(tester, shotKey, helper, 'sc02-a-01-login');

      // Вкладка «Почта» → email → «Продолжить».
      await tester.tap(find.text('Почта'));
      await tester.pump(const Duration(milliseconds: 300));
      final emailField = find.byType(TextField);
      expect(emailField, findsOneWidget);
      await tester.enterText(emailField, email);
      await tester.pump(const Duration(milliseconds: 200));
      await _unfocus(tester);
      await sc01CaptureAndSend(shotKey, helper, 'sc02-a-02-email-filled');

      final continueButton = find.text('Продолжить');
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pump(const Duration(milliseconds: 300));
      await pumpSc01Until(
        tester,
        () =>
            find.text('Подтверждение').evaluate().isNotEmpty &&
            find.text('Подтвердить код').evaluate().isNotEmpty,
        description: 'OTP-экран входа по email',
      );
      await pumpSc01Until(
        tester,
        () => find.byType(LoginScreen).evaluate().isEmpty,
        description: 'переход LoginScreen → OtpScreen',
      );
      expect(
        find.textContaining('Код отправлен на ', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('${email.substring(0, 2)}***@', findRichText: true),
        findsOneWidget,
        reason: 'маска email на OTP-экране',
      );
      await sc01CaptureAndSend(shotKey, helper, 'sc02-a-03-otp-step');

      // OTP из БД (TESTING: реальная почта не уходит).
      final otp = await _waitOtp(helper, userId);
      expect(otp['found'], isTrue, reason: 'OTP login не найден в БД');
      expect(otp['type'], 'login');
      expect(otp['new_email'], isNull);
      expect(otp['attempts'], 0);
      final code = otp['code'] as String;
      expect(RegExp(r'^\d{6}$').hasMatch(code), isTrue);

      await _enterCode(tester, code);
      await sc01CaptureAndSend(shotKey, helper, 'sc02-a-04-code-entered');

      final confirmButton = find.text('Подтвердить код');
      await tester.ensureVisible(confirmButton);
      await tester.tap(confirmButton);
      await tester.pump(const Duration(milliseconds: 300));
      await pumpSc01Until(
        tester,
        () =>
            auth!.isLoggedIn &&
            find.text('Вы вошли в аккаунт').evaluate().isNotEmpty &&
            find.byType(LoginScreen).evaluate().isEmpty &&
            find.byType(OtpScreen).evaluate().isEmpty,
        description: 'UI: вход выполнен, корень показывает аккаунт',
      );
      expect(
        find.descendant(of: find.byType(_Sc02Root), matching: find.text(email)),
        findsOneWidget,
      );
      expect(find.text('ID: $userId'), findsOneWidget);
      await sc01CaptureAndSend(shotKey, helper, 'sc02-a-05-logged-in');

      await _assertLoggedIn(
        helper: helper,
        auth: auth,
        userId: userId,
        email: email,
        phone: phone,
        otpType: 'login',
        otpMailEmail: email,
      );
    } finally {
      if (appPumped) {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      }
      ApiSession.reset();
      ApiService.stopHealthCheck();
      ApiService.resetClient();
      ApiService.clearCache();
      ApiService.resetCookiesLoading();
      auth?.dispose();
      if (userId > 0) {
        try {
          await helper.cleanupLogin(userId: userId, email: email);
        } on Object catch (e) {
          sc01Log('SC-02 cleanup failed for user_id=$userId: $e');
        }
      }
      helper.close();
    }
  }, skip: guardError != null);

  testWidgets('SC-02: вход по телефону без email (login_email_fill)', (
    tester,
  ) async {
    final helper = Sc01HelperClient(baseUrl: kSc01HelperUrl);
    final runId =
        '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-'
        '${DateTime.now().microsecond % 1000}';
    final fillEmail = 'sc02-$runId-fill@example.test';

    var userId = 0;
    var appPumped = false;
    AuthProvider? auth;
    try {
      final seeded = await helper.seedLogin();
      userId = (seeded['user_id'] as num).toInt();
      final phone = seeded['phone'] as String;
      expect(userId, greaterThan(0));
      expect(seeded['email'], isNull);
      expect(RegExp(r'^\+7\d{10}$').hasMatch(phone), isTrue);

      final shotKey = GlobalKey();
      auth = await _startFreshApp(tester, shotKey);
      appPumped = true;
      await _openLogin(tester, shotKey, helper, 'sc02-b-01-login');

      // Вкладка «Телефон» активна по умолчанию: 10 цифр без +7.
      final phoneField = find.byType(TextField);
      expect(phoneField, findsOneWidget);
      await tester.enterText(phoneField, phone.substring(2));
      await tester.pump(const Duration(milliseconds: 300));
      await _unfocus(tester);
      await sc01CaptureAndSend(shotKey, helper, 'sc02-b-02-phone-filled');

      // OTP ещё не создан: сначала шаг «Укажите email».
      final beforeOtp = await helper.otpLogin(userId);
      expect(beforeOtp['found'], isFalse);

      final continueButton = find.text('Продолжить');
      await tester.ensureVisible(continueButton);
      await tester.tap(continueButton);
      await tester.pump(const Duration(milliseconds: 300));
      await pumpSc01Until(
        tester,
        () =>
            find.text('Укажите email').evaluate().isNotEmpty &&
            find.byType(LoginScreen).evaluate().isEmpty,
        description: 'экран «Укажите email» (login_email_fill)',
      );
      expect(find.textContaining('Мы нашли ваш аккаунт'), findsOneWidget);
      expect(find.textContaining('по номеру $phone'), findsOneWidget);
      final emailFillScreen = find.byType(EmailInputScreen);
      expect(emailFillScreen, findsOneWidget);
      expect(
        find.descendant(of: emailFillScreen, matching: find.text('Продолжить')),
        findsOneWidget,
        reason: 'кнопка «Продолжить» на шаге email',
      );
      expect(
        (await helper.otpLogin(userId))['found'],
        isFalse,
        reason: 'OTP не должен создаваться до ввода email',
      );
      await sc01CaptureAndSend(shotKey, helper, 'sc02-b-03-email-fill-step');

      // Ввод email → «Продолжить» → OTP-экран.
      final fillField = find.descendant(
        of: emailFillScreen,
        matching: find.byType(TextField),
      );
      expect(fillField, findsOneWidget);
      await tester.enterText(fillField, fillEmail);
      await tester.pump(const Duration(milliseconds: 200));
      await _unfocus(tester);
      await sc01CaptureAndSend(shotKey, helper, 'sc02-b-04-email-fill-filled');

      final sendButton = find.descendant(
        of: emailFillScreen,
        matching: find.text('Продолжить'),
      );
      await tester.ensureVisible(sendButton);
      await tester.tap(sendButton);
      await tester.pump(const Duration(milliseconds: 300));
      await pumpSc01Until(
        tester,
        () =>
            find.text('Подтверждение').evaluate().isNotEmpty &&
            find.byType(EmailInputScreen).evaluate().isEmpty,
        description: 'OTP-экран login_email_fill',
      );
      expect(
        find.textContaining(
          '${fillEmail.substring(0, 2)}***@',
          findRichText: true,
        ),
        findsOneWidget,
        reason: 'маска указанного email на OTP-экране',
      );
      await sc01CaptureAndSend(shotKey, helper, 'sc02-b-05-otp-step');

      final otp = await _waitOtp(helper, userId);
      expect(otp['found'], isTrue, reason: 'OTP login_email_fill не найден');
      expect(otp['type'], 'login_email_fill');
      expect(otp['new_email'], fillEmail);
      expect(otp['attempts'], 0);
      final code = otp['code'] as String;
      expect(RegExp(r'^\d{6}$').hasMatch(code), isTrue);

      await _enterCode(tester, code);
      await sc01CaptureAndSend(shotKey, helper, 'sc02-b-06-code-entered');

      final confirmButton = find.text('Подтвердить код');
      await tester.ensureVisible(confirmButton);
      await tester.tap(confirmButton);
      await tester.pump(const Duration(milliseconds: 300));
      await pumpSc01Until(
        tester,
        () =>
            auth!.isLoggedIn &&
            find.text('Вы вошли в аккаунт').evaluate().isNotEmpty &&
            find.byType(LoginScreen).evaluate().isEmpty &&
            find.byType(EmailInputScreen).evaluate().isEmpty &&
            find.byType(OtpScreen).evaluate().isEmpty,
        description: 'UI: вход выполнен после login_email_fill',
      );
      expect(
        find.descendant(
          of: find.byType(_Sc02Root),
          matching: find.text(fillEmail),
        ),
        findsOneWidget,
      );
      expect(find.text('ID: $userId'), findsOneWidget);
      await sc01CaptureAndSend(shotKey, helper, 'sc02-b-07-logged-in');

      await _assertLoggedIn(
        helper: helper,
        auth: auth,
        userId: userId,
        email: fillEmail,
        phone: phone,
        otpType: 'login_email_fill',
        otpMailEmail: fillEmail,
      );
    } finally {
      if (appPumped) {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      }
      ApiSession.reset();
      ApiService.stopHealthCheck();
      ApiService.resetClient();
      ApiService.clearCache();
      ApiService.resetCookiesLoading();
      auth?.dispose();
      if (userId > 0) {
        try {
          await helper.cleanupLogin(userId: userId, email: fillEmail);
        } on Object catch (e) {
          sc01Log('SC-02 cleanup failed for user_id=$userId: $e');
        }
      }
      helper.close();
    }
  }, skip: guardError != null);
}
