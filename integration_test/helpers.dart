// integration_test/helpers.dart
//
// Помощники Flutter integration-теста SC-01 (смена email через OTP):
//  - guard как в web spec (E2E_SC01_ALLOW=1 + E2E_BASE_URL, не прод);
//  - клиент к host-bridge (`tool/sc01_helper_server.dart`), который читает
//    и пишет ТОЛЬКО тестовую БД commonu1_test через `sc01-db.php`;
//  - транспортный клиент, перенаправляющий запросы ApiService на тестовый
//    стенд (router.testing.php: TESTING=true, commonu1_test);
//  - ожидание UI без pumpAndSettle (правило 100: спиннеры/скелетоны).
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// Разрешение на запуск SC-01 (`--dart-define=E2E_SC01_ALLOW=1`).
const String kSc01Allow = String.fromEnvironment('E2E_SC01_ALLOW');

/// Разрешение на запуск SC-02 (`--dart-define=E2E_SC02_ALLOW=1`).
const String kSc02Allow = String.fromEnvironment('E2E_SC02_ALLOW');

/// Разрешение на запуск SC-03 (`--dart-define=E2E_SC03_ALLOW=1`).
const String kSc03Allow = String.fromEnvironment('E2E_SC03_ALLOW');

/// Разрешение на запуск SC-05 (`--dart-define=E2E_SC05_ALLOW=1`).
const String kSc05Allow = String.fromEnvironment('E2E_SC05_ALLOW');

/// Разрешение на запуск SC-04 (`--dart-define=E2E_SC04_ALLOW=1`).
const String kSc04Allow = String.fromEnvironment('E2E_SC04_ALLOW');

/// Разрешение на запуск SC-08 (`--dart-define=E2E_SC08_ALLOW=1`).
const String kSc08Allow = String.fromEnvironment('E2E_SC08_ALLOW');

/// Базовый URL тестового стенда (`--dart-define=E2E_BASE_URL=...`).
const String kE2eBaseUrl = String.fromEnvironment('E2E_BASE_URL');

/// Базовый URL host-bridge для команд `sc01-db.php`.
const String kSc01HelperUrl = String.fromEnvironment(
  'E2E_SC01_HELPER_URL',
  defaultValue: 'http://127.0.0.1:8098',
);

const Set<String> _prodHosts = <String>{
  'xn--80abvyjk6cts.xn--p1ai',
  'www.xn--80abvyjk6cts.xn--p1ai',
};

/// Проверяет guard SC-01. Возвращает причину отказа или `null`, если можно
/// запускать сценарий (только не-прод стенд + явное разрешение).
String? sc01GuardError() {
  if (kSc01Allow != '1') {
    return 'SC-01 меняет email в БД: задайте --dart-define=E2E_SC01_ALLOW=1';
  }
  final base = Uri.tryParse(kE2eBaseUrl);
  if (base == null ||
      base.host.isEmpty ||
      (base.scheme != 'http' && base.scheme != 'https')) {
    return 'SC-01: задайте --dart-define=E2E_BASE_URL=http://127.0.0.1:<port>';
  }
  if (_prodHosts.contains(base.host.toLowerCase())) {
    return 'SC-01: прод-хост запрещён (${base.host})';
  }
  final helper = Uri.tryParse(kSc01HelperUrl);
  if (helper == null ||
      helper.host.isEmpty ||
      (helper.scheme != 'http' && helper.scheme != 'https')) {
    return 'SC-01: некорректный E2E_SC01_HELPER_URL';
  }
  return null;
}

/// Проверяет guard SC-02 (вход по OTP пишет тестового пользователя в БД).
/// Возвращает причину отказа или `null`, если можно запускать сценарий.
String? sc02GuardError() {
  if (kSc02Allow != '1') {
    return 'SC-02 пишет тестового пользователя в БД: '
        'задайте --dart-define=E2E_SC02_ALLOW=1';
  }
  final base = Uri.tryParse(kE2eBaseUrl);
  if (base == null ||
      base.host.isEmpty ||
      (base.scheme != 'http' && base.scheme != 'https')) {
    return 'SC-02: задайте --dart-define=E2E_BASE_URL=http://127.0.0.1:<port>';
  }
  if (_prodHosts.contains(base.host.toLowerCase())) {
    return 'SC-02: прод-хост запрещён (${base.host})';
  }
  final helper = Uri.tryParse(kSc01HelperUrl);
  if (helper == null ||
      helper.host.isEmpty ||
      (helper.scheme != 'http' && helper.scheme != 'https')) {
    return 'SC-02: некорректный E2E_SC01_HELPER_URL';
  }
  return null;
}

/// Проверяет guard SC-03. Возвращает причину отказа или `null`, если можно
/// запускать сценарий (только не-прод стенд + явное разрешение).
String? sc03GuardError() {
  if (kSc03Allow != '1' && kSc01Allow != '1') {
    return 'SC-03 пишет в БД: задайте --dart-define=E2E_SC03_ALLOW=1';
  }
  final base = Uri.tryParse(kE2eBaseUrl);
  if (base == null ||
      base.host.isEmpty ||
      (base.scheme != 'http' && base.scheme != 'https')) {
    return 'SC-03: задайте --dart-define=E2E_BASE_URL=http://127.0.0.1:<port>';
  }
  if (_prodHosts.contains(base.host.toLowerCase())) {
    return 'SC-03: прод-хост запрещён (${base.host})';
  }
  final helper = Uri.tryParse(kSc01HelperUrl);
  if (helper == null ||
      helper.host.isEmpty ||
      (helper.scheme != 'http' && helper.scheme != 'https')) {
    return 'SC-03: некорректный E2E_SC01_HELPER_URL';
  }
  return null;
}

/// Проверяет guard SC-05 (отмена заказа пишет в тестовую БД).
/// Возвращает причину отказа или `null`, если можно запускать сценарий.
String? sc05GuardError() {
  if (kSc05Allow != '1') {
    return 'SC-05 пишет в тестовую БД: задайте '
        '--dart-define=E2E_SC05_ALLOW=1';
  }
  final base = Uri.tryParse(kE2eBaseUrl);
  if (base == null ||
      base.host.isEmpty ||
      (base.scheme != 'http' && base.scheme != 'https')) {
    return 'SC-05: задайте --dart-define=E2E_BASE_URL=http://127.0.0.1:<port>';
  }
  if (_prodHosts.contains(base.host.toLowerCase())) {
    return 'SC-05: прод-хост запрещён (${base.host})';
  }
  final helper = Uri.tryParse(kSc01HelperUrl);
  if (helper == null ||
      helper.host.isEmpty ||
      (helper.scheme != 'http' && helper.scheme != 'https')) {
    return 'SC-05: некорректный E2E_SC01_HELPER_URL';
  }
  return null;
}

/// Проверяет guard SC-04 (оформление заказа пишет в тестовую БД).
/// Возвращает причину отказа или `null`, если можно запускать сценарий.
String? sc04GuardError() {
  if (kSc04Allow != '1') {
    return 'SC-04 оформляет заказ в БД: задайте '
        '--dart-define=E2E_SC04_ALLOW=1';
  }
  final base = Uri.tryParse(kE2eBaseUrl);
  if (base == null ||
      base.host.isEmpty ||
      (base.scheme != 'http' && base.scheme != 'https')) {
    return 'SC-04: задайте --dart-define=E2E_BASE_URL=http://127.0.0.1:<port>';
  }
  if (_prodHosts.contains(base.host.toLowerCase())) {
    return 'SC-04: прод-хост запрещён (${base.host})';
  }
  final helper = Uri.tryParse(kSc01HelperUrl);
  if (helper == null ||
      helper.host.isEmpty ||
      (helper.scheme != 'http' && helper.scheme != 'https')) {
    return 'SC-04: некорректный E2E_SC01_HELPER_URL';
  }
  return null;
}

/// Проверяет guard SC-08 (избранное пишет в тестовую БД).
/// Возвращает причину отказа или `null`, если можно запускать сценарий.
String? sc08GuardError() {
  if (kSc08Allow != '1') {
    return 'SC-08 пишет в тестовую БД: задайте '
        '--dart-define=E2E_SC08_ALLOW=1';
  }
  final base = Uri.tryParse(kE2eBaseUrl);
  if (base == null ||
      base.host.isEmpty ||
      (base.scheme != 'http' && base.scheme != 'https')) {
    return 'SC-08: задайте --dart-define=E2E_BASE_URL=http://127.0.0.1:<port>';
  }
  if (_prodHosts.contains(base.host.toLowerCase())) {
    return 'SC-08: прод-хост запрещён (${base.host})';
  }
  final helper = Uri.tryParse(kSc01HelperUrl);
  if (helper == null ||
      helper.host.isEmpty ||
      (helper.scheme != 'http' && helper.scheme != 'https')) {
    return 'SC-08: некорректный E2E_SC01_HELPER_URL';
  }
  return null;
}

/// Клиент host-bridge (`tool/sc01_helper_server.dart`).
///
/// Все команды уходят на Beget в `tests/e2e/helpers/sc01-db.php` с
/// `SC01_DB_ENV=testing` (helper сам отказывается работать не с `*_test`).
class Sc01HelperClient {
  /// Создаёт клиент к host-bridge по адресу [baseUrl].
  Sc01HelperClient({required String baseUrl})
    : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');

  final String _baseUrl;
  final http.Client _client = http.Client();

  /// Создаёт тестового пользователя (old/new email, remember_token).
  Future<Map<String, dynamic>> seed({
    required String oldEmail,
    required String newEmail,
  }) => _get('/seed', <String, String>{'old': oldEmail, 'new': newEmail});

  /// Последний OTP `email_change` пользователя из `otp_codes`.
  Future<Map<String, dynamic>> otp(int userId) =>
      _get('/otp', <String, String>{'user_id': '$userId'});

  /// Состояние пользователя/подписчика/токенов/OTP в БД.
  Future<Map<String, dynamic>> state(int userId, String token) =>
      _get('/state', <String, String>{'user_id': '$userId', 'token': token});

  /// Записи тестового лога писем (TESTING: skip SMTP + лог).
  Future<Map<String, dynamic>> mailLog(String email) =>
      _get('/mail-log', <String, String>{'email': email});

  /// Удаляет тестовые данные пользователя.
  Future<void> cleanup({
    required int userId,
    required String oldEmail,
    required String newEmail,
  }) async {
    await _get('/cleanup', <String, String>{
      'user_id': '$userId',
      'old': oldEmail,
      'new': newEmail,
    });
  }

  /// SC-02/SC-03: тестовый пользователь для входа по OTP.
  ///
  /// Без [email] → `users.email = NULL` (сценарий `login_email_fill`).
  /// [phone] опционален (`+7XXXXXXXXXX`), иначе генерируется.
  Future<Map<String, dynamic>> seedLogin({
    String email = '',
    String phone = '',
  }) => _get('/seed-login', <String, String>{
    'email': email.isEmpty ? '-' : email,
    if (phone.isNotEmpty) 'phone': phone,
  });

  /// SC-02/SC-03: последний OTP входа (`login`/`login_email_fill`).
  Future<Map<String, dynamic>> otpLogin(int userId) =>
      _get('/otp-login', <String, String>{'user_id': '$userId'});

  /// SC-02: состояние пользователя в БД после входа по OTP.
  Future<Map<String, dynamic>> stateLogin(int userId, [String token = '']) =>
      _get('/state-login', <String, String>{
        'user_id': '$userId',
        if (token.isNotEmpty) 'token': token,
      });

  /// SC-02: удаляет тестовые данные пользователя входа.
  Future<void> cleanupLogin({required int userId, String email = ''}) async {
    await _get('/cleanup-login', <String, String>{
      'user_id': '$userId',
      if (email.isNotEmpty) 'email': email,
    });
  }

  /// SC-03: тестовый товар с остатком в commonu1_test.
  Future<Map<String, dynamic>> sc03Product(String slug) =>
      _get('/sc03-product', <String, String>{'slug': slug});

  /// SC-03: состояние корзин (user + guest token) в БД.
  Future<Map<String, dynamic>> sc03State({
    required int userId,
    String guestToken = '',
  }) => _get('/sc03-state', <String, String>{
    'user_id': '$userId',
    if (guestToken.isNotEmpty) 'guest_token': guestToken,
  });

  /// SC-03: удаляет тестовые данные (user/carts/otp/product).
  Future<void> sc03Cleanup({
    required int userId,
    String email = '',
    String guestToken = '',
    int productId = 0,
  }) async {
    await _get('/sc03-cleanup', <String, String>{
      'user_id': '$userId',
      if (email.isNotEmpty) 'email': email,
      if (guestToken.isNotEmpty) 'guest_token': guestToken,
      'product_id': '$productId',
    });
  }

  /// SC-05: создаёт пользователя, товар, остатки, бонусы и заказ
  /// (`awaiting_payment`, COD, не оплачен) в commonu1_test.
  Future<Map<String, dynamic>> sc05Seed({
    required String email,
    required String slug,
  }) => _get('/sc05-seed', <String, String>{'email': email, 'slug': slug});

  /// SC-05: состояние заказа/остатков/бонусов/уведомлений в БД.
  Future<Map<String, dynamic>> sc05State({
    required int orderId,
    required int productId,
    required int batchId,
    required int userId,
  }) => _get('/sc05-state', <String, String>{
    'order_id': '$orderId',
    'product_id': '$productId',
    'batch_id': '$batchId',
    'user_id': '$userId',
  });

  /// SC-05: удаляет тестовые данные (заказ/товар/бонусы/пользователь).
  Future<void> sc05Cleanup({
    required int userId,
    required int orderId,
    required int productId,
    required int batchId,
  }) async {
    await _get('/sc05-cleanup', <String, String>{
      'user_id': '$userId',
      'order_id': '$orderId',
      'product_id': '$productId',
      'batch_id': '$batchId',
    });
  }

  /// SC-04: тестовый пользователь + товар (stock>0) + магазин + корзина.
  Future<Map<String, dynamic>> sc04Seed({
    required String email,
    required String slug,
  }) => _get('/sc04-seed', <String, String>{'email': email, 'slug': slug});

  /// SC-04: состояние заказа/позиций/корзины/остатка/предпочтений в БД.
  Future<Map<String, dynamic>> sc04State({
    required int userId,
    required int productId,
  }) => _get('/sc04-state', <String, String>{
    'user_id': '$userId',
    'product_id': '$productId',
  });

  /// SC-04: удаляет тестовые данные (заказ/позиции/товар/магазин/пользователь).
  Future<void> sc04Cleanup({
    required int userId,
    required String email,
    required int productId,
    required int storeId,
  }) async {
    await _get('/sc04-cleanup', <String, String>{
      'user_id': '$userId',
      'email': email,
      'product_id': '$productId',
      'store_id': '$storeId',
    });
  }

  /// SC-08: создаёт пользователя, токен и активный товар в commonu1_test.
  Future<Map<String, dynamic>> sc08Seed({
    required String email,
    required String slug,
  }) => _get('/sc08-seed', <String, String>{'email': email, 'slug': slug});

  /// SC-08: состояние wishlist (строки/активные/флаг товара) в БД.
  Future<Map<String, dynamic>> sc08State({
    required int userId,
    required int productId,
  }) => _get('/sc08-state', <String, String>{
    'user_id': '$userId',
    'product_id': '$productId',
  });

  /// SC-08: удаляет тестовые данные (wishlist/токены/товар/пользователь).
  Future<void> sc08Cleanup({
    required int userId,
    required int productId,
  }) async {
    await _get('/sc08-cleanup', <String, String>{
      'user_id': '$userId',
      'product_id': '$productId',
    });
  }

  /// Отправляет PNG-скриншот в host-bridge (`/tmp/sc01_shots`).
  Future<void> screenshot(String name, List<int> pngBytes) async {
    final uri = Uri.parse(
      '$_baseUrl/shot',
    ).replace(queryParameters: <String, String>{'name': name});
    final response = await _client
        .post(
          uri,
          headers: <String, String>{'Content-Type': 'image/png'},
          body: pngBytes,
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw StateError(
        'SC-01 helper /shot: HTTP ${response.statusCode} ${response.body}',
      );
    }
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> query,
  ) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 45));
    if (response.statusCode != 200) {
      throw StateError(
        'SC-01 helper $path: HTTP ${response.statusCode} ${response.body}',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw StateError('SC-01 helper $path: unexpected body ${response.body}');
    }
    return decoded;
  }

  /// Закрывает HTTP-клиент.
  void close() => _client.close();
}

/// HTTP-клиент, перенаправляющий запросы приложения на тестовый стенд.
///
/// Прод-адрес API зашит в `ApiConfig.baseUrl`; тест не меняет `lib/`, а
/// подменяет только транспорт `ApiService.client` на время прогона.
class Sc01StandClient extends http.BaseClient {
  /// Создаёт клиент, который шлёт все запросы на [baseUrl].
  Sc01StandClient(String baseUrl)
    : _base = Uri.parse(baseUrl),
      _inner = http.Client();

  final Uri _base;
  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request is! http.Request) {
      throw UnsupportedError('SC-01 stand client supports http.Request only');
    }
    final target = _base.replace(
      path: request.url.path,
      query: request.url.hasQuery ? request.url.query : null,
    );
    final forwarded = http.Request(request.method, target)
      ..headers.addAll(request.headers)
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects
      ..persistentConnection = request.persistentConnection
      ..bodyBytes = request.bodyBytes;
    return _inner.send(forwarded);
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}

/// Ждёт выполнения [condition], прокачивая кадры (без `pumpAndSettle` —
/// правило 100: на экране бывают спиннеры/скелетоны).
Future<void> pumpSc01Until(
  WidgetTester tester,
  bool Function() condition, {
  required String description,
  Duration timeout = const Duration(seconds: 25),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (condition()) return;
  }
  fail('SC-01 timeout: $description');
}

/// Проверяет, что в тестовом логе писем есть skip-запись для [to].
bool hasSc01MailTo(
  List<dynamic> entries,
  String to, {
  bool requireSubject = false,
}) {
  for (final entry in entries) {
    if (entry is! Map) continue;
    final message = entry['message'];
    final context = entry['context'];
    if (message is! String ||
        (!message.contains('sendSmtpMail skipped') &&
            !message.contains('sendSmtpMail: TESTING')) ||
        context is! Map) {
      continue;
    }
    if (context['to'] != to) continue;
    if (requireSubject) {
      final subject = context['subject'];
      if (subject is! String || subject.isEmpty) continue;
    }
    return true;
  }
  return false;
}

/// Снимает скриншот корневого [RepaintBoundary] и отправляет его в
/// host-bridge. Ошибки скриншотов не роняют сценарий (best-effort).
Future<void> sc01CaptureAndSend(
  GlobalKey boundaryKey,
  Sc01HelperClient helper,
  String name,
) async {
  try {
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return;
    await helper.screenshot(name, data.buffer.asUint8List());
  } on Object catch (e) {
    sc01Log('SC-01 screenshot $name skipped: $e');
  }
}

/// Пишет отладочное сообщение в лог теста (не `print`).
void sc01Log(String message) {
  if (kDebugMode) {
    debugPrint(message);
  }
}
