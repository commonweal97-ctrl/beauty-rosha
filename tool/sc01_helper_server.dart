// tool/sc01_helper_server.dart
//
// Host-bridge для Flutter integration-теста SC-01 (iOS-симулятор).
//
// Симулятор не умеет запускать `ssh`, поэтому тест ходит по HTTP на этот
// локальный сервер (Mac), а сервер выполняет команды `tests/e2e/helpers/
// sc01-db.php` на Beget через `ssh beget` с `SC01_DB_ENV=testing`
// (только БД `*_test`; helper сам отказывается работать с прод-БД).
//
// Запуск (Mac, из корня Flutter-репозитория):
//   dart run tool/sc01_helper_server.dart
//   dart run tool/sc01_helper_server.dart --port=8098
//
// Эндпоинты (только 127.0.0.1):
//   GET /health
//   GET /seed?old=<email>&new=<email>
//   GET /otp?user_id=<id>
//   GET /state?user_id=<id>&token=<seed token>
//   GET /mail-log?email=<email>
//   GET /cleanup?user_id=<id>&old=<email>&new=<email>
//   GET /seed-login?email=<email|->&phone=<+7XXXXXXXXXX> (SC-02/SC-03)
//   GET /otp-login?user_id=<id>                         (SC-02/SC-03)
//   GET /state-login?user_id=<id>&token=<remember_token> (SC-02)
//   GET /cleanup-login?user_id=<id>&email=<email>       (SC-02)
//   GET /sc03-product?slug=<slug>                       (SC-03)
//   GET /sc03-state?user_id=<id>&guest_token=<64hex>    (SC-03)
//   GET /sc03-cleanup?user_id=<id>&email=<email>&guest_token=<64hex>&product_id=<id>
//   GET /sc05-seed?email=<email>&slug=<sc05-...>        (SC-05)
//   GET /sc05-state?order_id=<id>&product_id=<id>&batch_id=<id>&user_id=<id>
//   GET /sc05-cleanup?user_id=<id>&order_id=<id>&product_id=<id>&batch_id=<id>
//   GET /sc08-seed?email=<email>&slug=<sc08-...>         (SC-08)
//   GET /sc08-state?user_id=<id>&product_id=<id>         (SC-08)
//   GET /sc08-cleanup?user_id=<id>&product_id=<id>       (SC-08)
//   POST /shot?name=<name>   (PNG-скриншот -> /tmp/sc01_shots/<name>.png)
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

const String _defaultPort = '8098';
const String _defaultShotsDir = '/tmp/sc01_shots';
const String _remoteRoot = '/home/c/commonu1/razrabotka/public_html';
const String _remoteHelper = 'tests/e2e/helpers/sc01-db.php';
const String _remoteSc02Helper = 'tests/e2e/helpers/sc02-db.php';
const String _remoteSc04Helper = 'tests/e2e/helpers/sc04-db.php';
const String _remoteMailLog = '/tmp/sc01_mail.log';

final RegExp _emailRe = RegExp(
  r'^[a-z0-9][a-z0-9._+-]{0,63}@[a-z0-9.-]+\.[a-z]{2,}$',
  caseSensitive: false,
);
final RegExp _idRe = RegExp(r'^\d{1,12}$');
final RegExp _tokenRe = RegExp(r'^[a-fA-F0-9]{64}$');
final RegExp _nameRe = RegExp(r'^[a-z0-9_-]{1,64}$');
final RegExp _phoneRe = RegExp(r'^\+7\d{10}$');

/// Точка входа host-bridge.
Future<void> main(List<String> args) async {
  final rawPort =
      _argValue(args, '--port') ??
      Platform.environment['SC01_BRIDGE_PORT'] ??
      _defaultPort;
  final port = int.tryParse(rawPort);
  if (port == null || port <= 0 || port > 65535) {
    stderr.writeln('sc01-bridge: некорректный порт "$rawPort"');
    exitCode = 64;
    return;
  }
  final shotsDir =
      _argValue(args, '--shots-dir') ??
      Platform.environment['SC01_SHOTS_DIR'] ??
      _defaultShotsDir;

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('sc01-bridge: listening on http://127.0.0.1:$port');

  await for (final request in server) {
    unawaited(_handle(request, shotsDir));
  }
}

Future<void> _handle(HttpRequest request, String shotsDir) async {
  _BridgeResponse result;
  try {
    result = await _dispatch(request, shotsDir);
  } on Object catch (e) {
    result = _BridgeResponse(500, jsonEncode(<String, Object>{'error': '$e'}));
  }
  try {
    final response = request.response
      ..statusCode = result.status
      ..headers.contentType = ContentType.json
      ..write(result.body);
    await response.close();
  } on Object catch (_) {
    // Клиент уже отключился — ответ доставить некому.
  }
}

Future<_BridgeResponse> _dispatch(HttpRequest request, String shotsDir) async {
  final path = request.uri.path;
  final query = request.uri.queryParameters;

  if (request.method == 'GET' && path == '/health') {
    return const _BridgeResponse(200, '{"ok":true}');
  }
  if (request.method == 'POST' && path == '/shot') {
    return _handleShot(request, shotsDir);
  }
  if (request.method != 'GET') {
    return _error(405, 'method not allowed');
  }

  final String command;
  final List<String> cmdArgs;
  var helper = _remoteHelper;
  switch (path) {
    case '/seed':
      final oldEmail = query['old'] ?? '';
      final newEmail = query['new'] ?? '';
      if (!_emailRe.hasMatch(oldEmail) ||
          !_emailRe.hasMatch(newEmail) ||
          oldEmail == newEmail) {
        return _error(400, 'seed: некорректные old/new email');
      }
      command = 'seed';
      cmdArgs = <String>[oldEmail, newEmail];
    case '/otp':
      final userId = query['user_id'] ?? '';
      if (!_idRe.hasMatch(userId)) {
        return _error(400, 'otp: некорректный user_id');
      }
      command = 'otp';
      cmdArgs = <String>[userId];
    case '/state':
      final userId = query['user_id'] ?? '';
      final token = query['token'] ?? '';
      if (!_idRe.hasMatch(userId) || !_tokenRe.hasMatch(token)) {
        return _error(400, 'state: некорректные user_id/token');
      }
      command = 'state';
      cmdArgs = <String>[userId, token];
    case '/cleanup':
      final userId = query['user_id'] ?? '';
      final oldEmail = query['old'] ?? '';
      final newEmail = query['new'] ?? '';
      if (!_idRe.hasMatch(userId) ||
          (oldEmail.isNotEmpty && !_emailRe.hasMatch(oldEmail)) ||
          (newEmail.isNotEmpty && !_emailRe.hasMatch(newEmail))) {
        return _error(400, 'cleanup: некорректные параметры');
      }
      command = 'cleanup';
      cmdArgs = <String>[userId, oldEmail, newEmail];
    case '/mail-log':
      final email = query['email'] ?? '';
      if (email.isNotEmpty && !_emailRe.hasMatch(email)) {
        return _error(400, 'mail-log: некорректный email');
      }
      command = 'mail-log';
      cmdArgs = <String>[if (email.isNotEmpty) email];
    case '/seed-login':
      final rawEmail = query['email'] ?? '-';
      final email = rawEmail.isEmpty ? '-' : rawEmail;
      final phone = query['phone'] ?? '';
      if (email != '-' && !_emailRe.hasMatch(email)) {
        return _error(400, 'seed-login: некорректный email');
      }
      if (phone.isNotEmpty && !_phoneRe.hasMatch(phone)) {
        return _error(400, 'seed-login: некорректный phone');
      }
      helper = _remoteSc02Helper;
      command = 'seed-login';
      cmdArgs = <String>[email, if (phone.isNotEmpty) phone];
    case '/otp-login':
      final userId = query['user_id'] ?? '';
      if (!_idRe.hasMatch(userId)) {
        return _error(400, 'otp-login: некорректный user_id');
      }
      helper = _remoteSc02Helper;
      command = 'otp-login';
      cmdArgs = <String>[userId];
    case '/state-login':
      final userId = query['user_id'] ?? '';
      final token = query['token'] ?? '';
      if (!_idRe.hasMatch(userId) ||
          (token.isNotEmpty && !_tokenRe.hasMatch(token))) {
        return _error(400, 'state-login: некорректные user_id/token');
      }
      helper = _remoteSc02Helper;
      command = 'state-login';
      cmdArgs = <String>[userId, if (token.isNotEmpty) token];
    case '/cleanup-login':
      final userId = query['user_id'] ?? '';
      final email = query['email'] ?? '';
      if (!_idRe.hasMatch(userId) ||
          (email.isNotEmpty && !_emailRe.hasMatch(email))) {
        return _error(400, 'cleanup-login: некорректные параметры');
      }
      helper = _remoteSc02Helper;
      command = 'cleanup';
      cmdArgs = <String>[
        userId,
        if (email.isNotEmpty) ...<String>[email, email],
      ];
    case '/sc03-product':
      final slug = query['slug'] ?? '';
      if (!RegExp(r'^sc03-[a-z0-9-]{4,80}$').hasMatch(slug)) {
        return _error(400, 'sc03-product: некорректный slug');
      }
      command = 'sc03-product';
      cmdArgs = <String>[slug];
    case '/sc03-state':
      final userId = query['user_id'] ?? '';
      final token = query['guest_token'] ?? '';
      if (!_idRe.hasMatch(userId) ||
          (token.isNotEmpty && !_tokenRe.hasMatch(token))) {
        return _error(400, 'sc03-state: некорректные user_id/guest_token');
      }
      command = 'sc03-state';
      cmdArgs = <String>[userId, if (token.isNotEmpty) token];
    case '/sc03-cleanup':
      final userId = query['user_id'] ?? '';
      final email = query['email'] ?? '';
      final token = query['guest_token'] ?? '';
      final productId = query['product_id'] ?? '0';
      if (!_idRe.hasMatch(userId) ||
          (email.isNotEmpty && !_emailRe.hasMatch(email)) ||
          (token.isNotEmpty && !_tokenRe.hasMatch(token)) ||
          !_idRe.hasMatch(productId)) {
        return _error(400, 'sc03-cleanup: некорректные параметры');
      }
      command = 'sc03-cleanup';
      cmdArgs = <String>[
        userId,
        email,
        if (token.isNotEmpty) token else '-',
        productId,
      ];
    case '/sc05-seed':
      final email = query['email'] ?? '';
      final slug = query['slug'] ?? '';
      if (!_emailRe.hasMatch(email) ||
          !RegExp(r'^sc05-[a-z0-9-]{4,80}$').hasMatch(slug)) {
        return _error(400, 'sc05-seed: некорректные email/slug');
      }
      command = 'sc05-seed';
      cmdArgs = <String>[email, slug];
    case '/sc05-state':
      final orderId = query['order_id'] ?? '';
      final productId = query['product_id'] ?? '';
      final batchId = query['batch_id'] ?? '';
      final userId = query['user_id'] ?? '';
      if (!_idRe.hasMatch(orderId) ||
          !_idRe.hasMatch(productId) ||
          !_idRe.hasMatch(batchId) ||
          !_idRe.hasMatch(userId)) {
        return _error(400, 'sc05-state: некорректные id');
      }
      command = 'sc05-state';
      cmdArgs = <String>[orderId, productId, batchId, userId];
    case '/sc04-seed':
      final email = query['email'] ?? '';
      final slug = query['slug'] ?? '';
      if (!_emailRe.hasMatch(email) ||
          !RegExp(r'^sc04-[a-z0-9-]{4,80}$').hasMatch(slug)) {
        return _error(400, 'sc04-seed: некорректные email/slug');
      }
      helper = _remoteSc04Helper;
      command = 'seed';
      cmdArgs = <String>[email, slug];
    case '/sc04-state':
      final userId = query['user_id'] ?? '';
      final productId = query['product_id'] ?? '';
      if (!_idRe.hasMatch(userId) || !_idRe.hasMatch(productId)) {
        return _error(400, 'sc04-state: некорректные id');
      }
      helper = _remoteSc04Helper;
      command = 'state';
      cmdArgs = <String>[userId, productId];
    case '/sc04-cleanup':
      final userId = query['user_id'] ?? '';
      final email = query['email'] ?? '';
      final productId = query['product_id'] ?? '0';
      final storeId = query['store_id'] ?? '0';
      if (!_idRe.hasMatch(userId) ||
          (email.isNotEmpty && !_emailRe.hasMatch(email)) ||
          !_idRe.hasMatch(productId) ||
          !_idRe.hasMatch(storeId)) {
        return _error(400, 'sc04-cleanup: некорректные параметры');
      }
      helper = _remoteSc04Helper;
      command = 'cleanup';
      cmdArgs = <String>[userId, email, productId, storeId];
    case '/sc05-cleanup':
      final userId = query['user_id'] ?? '';
      final orderId = query['order_id'] ?? '';
      final productId = query['product_id'] ?? '';
      final batchId = query['batch_id'] ?? '';
      if (!_idRe.hasMatch(userId) ||
          !_idRe.hasMatch(orderId) ||
          !_idRe.hasMatch(productId) ||
          !_idRe.hasMatch(batchId)) {
        return _error(400, 'sc05-cleanup: некорректные id');
      }
      command = 'sc05-cleanup';
      cmdArgs = <String>[userId, orderId, productId, batchId];
    case '/sc08-seed':
      final email = query['email'] ?? '';
      final slug = query['slug'] ?? '';
      if (!_emailRe.hasMatch(email) ||
          !RegExp(r'^sc08-[a-z0-9-]{4,80}$').hasMatch(slug)) {
        return _error(400, 'sc08-seed: некорректные email/slug');
      }
      command = 'sc08-seed';
      cmdArgs = <String>[email, slug];
    case '/sc08-state':
      final userId = query['user_id'] ?? '';
      final productId = query['product_id'] ?? '';
      if (!_idRe.hasMatch(userId) || !_idRe.hasMatch(productId)) {
        return _error(400, 'sc08-state: некорректные id');
      }
      command = 'sc08-state';
      cmdArgs = <String>[userId, productId];
    case '/sc08-cleanup':
      final userId = query['user_id'] ?? '';
      final productId = query['product_id'] ?? '';
      if (!_idRe.hasMatch(userId) || !_idRe.hasMatch(productId)) {
        return _error(400, 'sc08-cleanup: некорректные id');
      }
      command = 'sc08-cleanup';
      cmdArgs = <String>[userId, productId];
    default:
      return _error(404, 'unknown endpoint: $path');
  }

  final helperName = helper.split('/').last;
  stdout.writeln('GET $path -> $helperName $command');
  final result = await _runDbHelper(command, cmdArgs, helper);
  final stdoutText = '${result.stdout}'.trim();
  if (result.exitCode != 0) {
    final stderrText = '${result.stderr}'.trim();
    stderr.writeln('$helperName $command failed: $stderrText');
    return _error(502, '$helperName $command failed: $stderrText');
  }
  if (stdoutText.isEmpty) {
    return _error(502, '$helperName $command: пустой ответ');
  }
  return _BridgeResponse(200, stdoutText);
}

Future<_BridgeResponse> _handleShot(
  HttpRequest request,
  String shotsDir,
) async {
  final name = request.uri.queryParameters['name'] ?? '';
  if (!_nameRe.hasMatch(name)) {
    return _error(400, 'shot: некорректное имя');
  }
  final builder = BytesBuilder(copy: false);
  await for (final chunk in request) {
    builder.add(chunk);
    if (builder.length > 20 * 1024 * 1024) {
      return _error(413, 'shot: файл слишком большой');
    }
  }
  final dir = Directory(shotsDir);
  await dir.create(recursive: true);
  final file = File('${dir.path}/$name.png');
  await file.writeAsBytes(builder.takeBytes(), flush: true);
  stdout.writeln('POST /shot -> ${file.path}');
  return _BridgeResponse(
    200,
    jsonEncode(<String, Object>{'ok': true, 'path': file.path}),
  );
}

Future<ProcessResult> _runDbHelper(
  String command,
  List<String> args,
  String helper,
) {
  final quoted = args.map(_shellQuote).join(' ');
  final tail = quoted.isEmpty ? command : '$command $quoted';
  final remote =
      'cd $_remoteRoot && SC01_DB_ENV=testing SC04_DB_ENV=testing '
      'SC01_MAIL_LOG=$_remoteMailLog php8.5 $helper $tail';
  return Process.run(
    'ssh',
    <String>['-o', 'BatchMode=yes', '-o', 'ConnectTimeout=10', 'beget', remote],
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
}

String _shellQuote(String value) {
  final escaped = value.replaceAll("'", r"'\''");
  return "'$escaped'";
}

_BridgeResponse _error(int status, String message) =>
    _BridgeResponse(status, jsonEncode(<String, Object>{'error': message}));

String? _argValue(List<String> args, String name) {
  final prefix = '$name=';
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg.startsWith(prefix)) {
      return arg.substring(prefix.length);
    }
    if (arg == name && i + 1 < args.length) {
      return args[i + 1];
    }
  }
  return null;
}

final class _BridgeResponse {
  const _BridgeResponse(this.status, this.body);

  final int status;
  final String body;
}
