// SC-10: поддержка — тикет → сообщение → закрытие/переоткрытие (Flutter).
//
// Сценарий «как пользователь» на реальных виджетах (SupportScreen,
// SupportChatScreen, SupportBadgeProvider, SupportService) поверх реального
// ApiService с MockClient по контракту SupportController:
//   Given: авторизованный пользователь (remember_token в ApiSession), обращений
//          нет, бейдж непрочитанных > 0.
//   When:  поддержка (бейдж сбрасывается) → «Создать» → валидация пустых полей
//          → создание обращения → чат тикета → сообщение клиента → ответ
//          поддержки (опрос) → админ закрыл тикет → список показывает «Закрыт»
//          → чат закрытого тикета → сообщение (toggle-status → send) →
//          тикет снова открыт.
//   Then:  контракт API и UI совпадают с бэкендом (SupportController /
//          SupportTicketService / SupportMessageService).
//
// Бэкенд-контракт (SSOT: app/Controllers/Api/SupportController.php):
//   GET  /api/support/my-tickets            → {success,data:{tickets[]}}
//   POST /api/support/create-ticket         → {success,data:{ticket_id,status}}
//   GET  /api/support/messages?ticket_id= → {success,data:[messages]} (массив)
//   POST /api/support/send                  → {success,data:{id,status}}
//   POST /api/support/toggle-status         → {success,data:{status}}
//   GET  /api/support/unread-count          → {success,data:{count}}
//   POST /api/support/unread-count/read     → {success,data:{count:0}}
//
// ВАЖНО: на устройстве/симуляторе нет доступа к БД бэкенда, поэтому HTTP-слой
// подменён MockClient'ом (контракт ответов 1:1 с SupportController). Серверная
// часть (БД, IDOR, rate-limit, admin-list, web) проверяется live-тестом
// tests/e2e/sc10_live.php и web-сценарием SC-10.
//
// Запуск (Mac, симулятор iOS / эмулятор Android):
//   flutter test integration_test/sc_10_support_test.dart

import 'dart:convert';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/support_badge_provider.dart';
import 'package:beauty_rosha/screens/profile/support_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _token = 'sc10-seed-remember-token';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: const <String, String>{'content-type': 'application/json'},
);

String _stamp(DateTime dt) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
      '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
}

/// Мок бэкенда по контракту SupportController (stateful: тикеты/сообщения).
class _Sc10Backend {
  _Sc10Backend({this.unreadCount = 0});

  /// Клиент-владелец тикетов.
  static const int clientId = 42;

  final List<Map<String, dynamic>> tickets = <Map<String, dynamic>>[];
  final Map<int, List<Map<String, dynamic>>> messages =
      <int, List<Map<String, dynamic>>>{};
  final List<String> calls = <String>[];
  final List<Uri> uris = <Uri>[];
  int unreadCount;

  int _nextTicketId = 501;
  int _nextMessageId = 1;
  DateTime _clock = DateTime.now();

  String _nextStamp() {
    _clock = _clock.add(const Duration(seconds: 1));
    return _stamp(_clock);
  }

  Map<String, dynamic>? _ticket(int id) {
    for (final ticket in tickets) {
      if (ticket['id'] == id) return ticket;
    }
    return null;
  }

  int _addMessage(int ticketId, int? userId, String text) {
    final id = _nextMessageId++;
    messages.putIfAbsent(ticketId, () => <Map<String, dynamic>>[]).add(
      <String, dynamic>{
        'id': id,
        'user_id': userId,
        'message': text,
        'created_at': _nextStamp(),
      },
    );
    return id;
  }

  /// Действие админа: ответ поддержки (waiting_reply + unread +1).
  int adminReply(int ticketId, String text) {
    final ticket = _ticket(ticketId)!;
    final id = _addMessage(ticketId, null, text);
    ticket['status'] = 'waiting_reply';
    ticket['unread'] = ((ticket['unread'] as int?) ?? 0) + 1;
    ticket['updated_at'] = _stamp(_clock);
    unreadCount += 1;
    return id;
  }

  /// Действие админа: закрытие тикета (toggle-status).
  void adminClose(int ticketId) {
    final ticket = _ticket(ticketId)!;
    ticket['status'] = 'closed';
    ticket['updated_at'] = _stamp(_clock);
  }

  Map<String, dynamic>? _body(http.Request req) {
    if (req.body.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(req.body);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  MockClient client() {
    return MockClient((http.Request req) async {
      final path = req.url.path;
      uris.add(req.url);
      calls.add('${req.method} $path');

      if (req.method == 'GET' && path == '/api/support/my-tickets') {
        final list = tickets
            .map(
              (Map<String, dynamic> t) => <String, dynamic>{
                'id': t['id'],
                'subject': t['subject'],
                'status': t['status'],
                'unread': t['unread'],
                'created_at': t['created_at'],
                'updated_at': t['updated_at'],
              },
            )
            .toList();
        return _json(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'tickets': list},
        });
      }

      if (req.method == 'POST' && path == '/api/support/create-ticket') {
        final body = _body(req);
        final subject = ((body?['subject'] as String?) ?? '').trim();
        final message = ((body?['message'] as String?) ?? '').trim();
        if (subject.isEmpty || message.isEmpty) {
          return _json(<String, dynamic>{
            'success': false,
            'message': 'Заполните тему и сообщение',
            'error': 'validation_error',
          });
        }
        final id = _nextTicketId++;
        final now = _stamp(_clock);
        tickets.add(<String, dynamic>{
          'id': id,
          'subject': subject,
          'status': 'waiting_reply',
          'unread': 0,
          'created_at': now,
          'updated_at': now,
        });
        messages[id] = <Map<String, dynamic>>[];
        _addMessage(id, clientId, message);
        _addMessage(
          id,
          null,
          'Здравствуйте! Мы получили ваше обращение и скоро ответим.',
        );
        final ticket = _ticket(id)!;
        ticket['unread'] = 1;
        unreadCount += 1;
        return _json(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'ticket_id': id, 'status': 'waiting_reply'},
        });
      }

      if (req.method == 'GET' && path == '/api/support/messages') {
        final ticketId = int.tryParse(
          req.url.queryParameters['ticket_id'] ?? '',
        );
        final ticket = ticketId == null ? null : _ticket(ticketId);
        if (ticketId == null || ticket == null) {
          return _json(<String, dynamic>{
            'success': false,
            'message': 'Нет доступа',
            'error': 'forbidden',
          }, 403);
        }
        // Чтение сообщений помечает ответы поддержки прочитанными.
        final unread = (ticket['unread'] as int?) ?? 0;
        ticket['unread'] = 0;
        unreadCount -= unread;
        if (unreadCount < 0) unreadCount = 0;
        final list = (messages[ticketId] ?? <Map<String, dynamic>>[])
            .map(Map<String, dynamic>.from)
            .toList();
        return _json(<String, dynamic>{'success': true, 'data': list});
      }

      if (req.method == 'POST' && path == '/api/support/send') {
        final body = _body(req);
        final ticketId = ((body?['ticket_id'] as num?) ?? 0).toInt();
        final text = ((body?['message'] as String?) ?? '').trim();
        if (ticketId <= 0 || text.isEmpty) {
          return _json(<String, dynamic>{
            'success': false,
            'message': 'Пустое сообщение',
            'error': 'validation_error',
          });
        }
        final ticket = _ticket(ticketId);
        if (ticket == null) {
          return _json(<String, dynamic>{
            'success': false,
            'message': 'Тикет не найден',
            'error': 'not_found',
          }, 404);
        }
        final id = _addMessage(ticketId, clientId, text);
        ticket['status'] = 'open';
        ticket['updated_at'] = _stamp(_clock);
        return _json(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'id': id, 'status': 'open'},
        });
      }

      if (req.method == 'POST' && path == '/api/support/toggle-status') {
        final body = _body(req);
        final ticketId = ((body?['ticket_id'] as num?) ?? 0).toInt();
        final ticket = _ticket(ticketId);
        if (ticket == null) {
          return _json(<String, dynamic>{
            'success': false,
            'message': 'Тикет не найден',
            'error': 'not_found',
          }, 404);
        }
        final next = ticket['status'] == 'closed' ? 'open' : 'closed';
        ticket['status'] = next;
        ticket['updated_at'] = _stamp(_clock);
        return _json(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'status': next},
        });
      }

      if (req.method == 'GET' && path == '/api/support/unread-count') {
        return _json(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'count': unreadCount},
        });
      }

      if (req.method == 'POST' && path == '/api/support/unread-count/read') {
        unreadCount = 0;
        for (final ticket in tickets) {
          ticket['unread'] = 0;
        }
        return _json(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'count': 0},
        });
      }

      return _json(<String, dynamic>{
        'success': false,
        'message': 'unexpected ${req.method} ${req.url.path}',
      }, 404);
    });
  }
}

/// Ждёт выполнения условия (реальные HTTP-фьючерсы MockClient + кадры).
Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 8),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    if (condition()) {
      await tester.pump();
      return;
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
  fail('Условие не выполнено за ${timeout.inSeconds} c');
}

ThemeData _testTheme() {
  return ThemeData(
    useMaterial3: true,
    extensions: const <ThemeExtension<AppColors>>[AppColors.light],
  );
}

Widget _host(SupportBadgeProvider badge) {
  return ChangeNotifierProvider<SupportBadgeProvider>.value(
    value: badge,
    child: MaterialApp(theme: _testTheme(), home: const SupportScreen()),
  );
}

bool _visible(String text) {
  return find.text(text).evaluate().isNotEmpty;
}

bool _containsText(String text) {
  return find.textContaining(text).evaluate().isNotEmpty;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'remember_token': _token,
    });
    ApiService.clearCache();
    ApiService.resetCookiesLoading();
    await ApiService.loadCookies();
  });

  tearDown(() {
    ApiService.resetClient();
    ApiService.resetCookiesLoading();
    ApiService.clearCache();
  });

  testWidgets(
    'SC-10: обращение → сообщение → ответ поддержки → закрытие → переоткрытие',
    (WidgetTester tester) async {
      final backend = _Sc10Backend(unreadCount: 2);
      ApiService.client = backend.client();
      final badge = SupportBadgeProvider()..increment(count: 2);

      await tester.pumpWidget(_host(badge));
      await _pumpUntil(
        tester,
        () =>
            backend.calls.contains('GET /api/support/my-tickets') &&
            backend.calls.contains('POST /api/support/unread-count/read'),
      );
      await tester.pumpAndSettle();

      // Then (пустое состояние + сброс бейджа при входе в поддержку).
      expect(find.text('Поддержка'), findsOneWidget);
      expect(find.text('Нет обращений'), findsOneWidget);
      expect(find.text('Создайте обращение — мы поможем'), findsOneWidget);
      expect(badge.unreadCount, 0);
      expect(backend.unreadCount, 0);
      expect(backend.calls, contains('GET /api/support/my-tickets'));

      // When: «Создать» → шторка нового обращения.
      await tester.tap(find.text('Создать'));
      await tester.pumpAndSettle();
      expect(find.text('Новое обращение'), findsOneWidget);
      expect(find.text('Опишите проблему и мы поможем'), findsOneWidget);

      // Then (валидация): пустая тема.
      await tester.tap(find.text('Отправить'));
      await tester.pump();
      expect(find.text('Укажите тему обращения'), findsOneWidget);
      expect(
        backend.calls.where((c) => c == 'POST /api/support/create-ticket'),
        isEmpty,
      );

      // Then (валидация): тема есть, описание пустое.
      final sheetFields = find.byType(TextField);
      expect(sheetFields, findsNWidgets(2));
      await tester.enterText(sheetFields.at(0), 'Проблема с доставкой');
      await tester.tap(find.text('Отправить'));
      await tester.pump();
      expect(find.text('Опишите вашу проблему'), findsOneWidget);
      expect(
        backend.calls.where((c) => c == 'POST /api/support/create-ticket'),
        isEmpty,
      );

      // When: заполнили и отправили → создание тикета и открытие чата.
      await tester.enterText(sheetFields.at(1), 'Заказ не пришёл');
      await tester.tap(find.text('Отправить'));
      await _pumpUntil(
        tester,
        () =>
            backend.tickets.isNotEmpty &&
            backend.calls.contains('POST /api/support/create-ticket') &&
            backend.calls.contains('GET /api/support/messages'),
      );
      await _pumpUntil(
        tester,
        () =>
            _visible('Заказ не пришёл') &&
            _containsText('Здравствуйте! Мы получили ваше обращение'),
      );
      await tester.pumpAndSettle();

      final ticketId = backend.tickets.first['id'] as int;
      expect(ticketId, 501);
      expect(find.text('Новое обращение'), findsNothing);
      expect(find.text('Проблема с доставкой'), findsOneWidget);
      expect(find.text('Обращение #$ticketId'), findsOneWidget);
      expect(find.text('Открыто'), findsOneWidget);
      expect(find.text('Сегодня'), findsOneWidget);
      expect(find.text('Заказ не пришёл'), findsOneWidget);
      expect(
        find.text('Здравствуйте! Мы получили ваше обращение и скоро ответим.'),
        findsOneWidget,
      );
      expect(backend.tickets.first['status'], 'waiting_reply');

      // When: сообщение клиента из чата.
      await tester.enterText(find.byType(TextField), 'Когда будет доставка?');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.arrow_upward));
      await _pumpUntil(
        tester,
        () =>
            backend.calls.contains('POST /api/support/send') &&
            backend.messages[ticketId]!.any(
              (m) => m['message'] == 'Когда будет доставка?',
            ) &&
            _visible('Когда будет доставка?'),
      );
      await tester.pumpAndSettle();

      expect(backend.tickets.first['status'], 'open');
      expect(find.text('Когда будет доставка?'), findsOneWidget);
      final chatField = tester.widget<TextField>(find.byType(TextField));
      expect(chatField.controller!.text, isEmpty);

      // When: админ ответил (приходит опросом каждые 3 с, after_id=3).
      backend.adminReply(ticketId, 'Курьер уже в пути');
      await _pumpUntil(
        tester,
        () => _visible('Курьер уже в пути'),
        timeout: const Duration(seconds: 10),
      );
      await tester.pumpAndSettle();

      expect(backend.tickets.first['status'], 'waiting_reply');
      expect(find.text('Курьер уже в пути'), findsOneWidget);
      // История сообщений не теряется при опросе.
      expect(find.text('Заказ не пришёл'), findsOneWidget);
      expect(find.text('Когда будет доставка?'), findsOneWidget);
      expect(
        backend.uris.any(
          (u) =>
              u.path == '/api/support/messages' &&
              u.queryParameters['ticket_id'] == '$ticketId' &&
              u.queryParameters['after_id'] == '3',
        ),
        isTrue,
      );

      // When: админ закрыл тикет; клиент возвращается к списку обращений.
      backend.adminClose(ticketId);
      ApiService.clearCache();
      await tester.tap(find.byIcon(Icons.arrow_back));
      await _pumpUntil(tester, () => _visible('Закрыт'));
      await tester.pumpAndSettle();

      expect(find.text('Проблема с доставкой'), findsOneWidget);
      expect(find.text('Закрыт'), findsOneWidget);

      // When: открываем закрытый тикет.
      ApiService.clearCache();
      await tester.tap(find.text('Проблема с доставкой'));
      await _pumpUntil(
        tester,
        () => _visible('Обращение #$ticketId') && _visible('Курьер уже в пути'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Закрыто'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).decoration?.hintText,
        'Обращение закрыто. Напишите, чтобы открыть...',
      );

      // When: клиент пишет в закрытом тикете → toggle-status, затем send.
      final beforeReopen = backend.calls.length;
      await tester.enterText(
        find.byType(TextField),
        'Проблема всё ещё актуальна',
      );
      await tester.pump();
      await tester.tap(find.byIcon(Icons.arrow_upward));
      await _pumpUntil(
        tester,
        () =>
            backend.tickets.first['status'] == 'open' &&
            backend.messages[ticketId]!.any(
              (m) => m['message'] == 'Проблема всё ещё актуальна',
            ) &&
            _visible('Проблема всё ещё актуальна'),
      );
      await tester.pumpAndSettle();

      final reopenCalls = backend.calls.sublist(beforeReopen);
      final toggleIndex = reopenCalls.indexOf(
        'POST /api/support/toggle-status',
      );
      final sendIndex = reopenCalls.indexOf('POST /api/support/send');
      expect(toggleIndex, isNot(-1));
      expect(sendIndex, isNot(-1));
      expect(toggleIndex, lessThan(sendIndex));
      expect(backend.tickets.first['status'], 'open');
      expect(find.text('Открыто'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).decoration?.hintText,
        'Сообщение...',
      );
      expect(find.text('Проблема всё ещё актуальна'), findsOneWidget);
      expect(find.text('Закрыто'), findsNothing);

      // Освобождаем таймеры экранов (periodic refresh/polling).
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets('SC-10: бейдж непрочитанных — load → markAsRead', (
    WidgetTester tester,
  ) async {
    final backend = _Sc10Backend(unreadCount: 1);
    ApiService.client = backend.client();
    final badge = SupportBadgeProvider();

    await badge.load();
    expect(badge.unreadCount, 1);
    expect(badge.isLoading, isFalse);
    expect(backend.calls, contains('GET /api/support/unread-count'));

    await tester.pumpWidget(_host(badge));
    await _pumpUntil(
      tester,
      () =>
          backend.calls.contains('POST /api/support/unread-count/read') &&
          badge.unreadCount == 0,
    );
    await tester.pumpAndSettle();

    expect(badge.unreadCount, 0);
    expect(backend.unreadCount, 0);
    expect(find.text('Нет обращений'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
