import 'dart:convert';

import 'package:beauty_rosha/screens/profile/assistant_chat/assistant_chat_controller.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock() {
  return MockClient((req) async {
    final p = req.url.path;
    if (p == '/api/assistant/history') {
      return _json({
        'success': true,
        'data': {
          'messages': <dynamic>[],
          'session_id': 's1',
          'greeting': 'Привет с сервера',
          'hint': 'Подсказка с сервера',
          'disclaimer': 'Дисклеймер с сервера',
        },
      });
    }
    if (p == '/api/assistant/chat') {
      return _json({
        'success': true,
        'data': {'text': 'Ответ', 'products': <dynamic>[], 'tool': 'faq'},
      });
    }
    return _json({'success': true});
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ApiService.resetCookiesLoading();
    ApiService.clearCache();
    ApiService.client = _mock();
  });
  tearDown(() => ApiService.resetClient);

  test('init: session_id + greeting/hint/disclaimer с сервера', () async {
    final c = AssistantChatController();
    await c.init();
    expect(c.sessionId, isNotEmpty);
    expect(c.greeting, 'Привет с сервера');
    expect(c.hint, 'Подсказка с сервера');
    expect(c.disclaimer, 'Дисклеймер с сервера');
    expect(c.messages.length, 1);
    expect(c.messages.first.text, 'Привет с сервера');
    expect(c.loading, isFalse);
  });

  test('send: user + assistant', () async {
    final c = AssistantChatController();
    await c.init();
    await c.send('привет');
    expect(c.messages.length, 3); // greeting + user + assistant
    expect(c.messages[1].isUser, isTrue);
    expect(c.messages.last.text, 'Ответ');
    expect(c.sending, isFalse);
  });

  test('send пустое — no-op', () async {
    final c = AssistantChatController();
    await c.init();
    final before = c.messages.length;
    await c.send('   ');
    expect(c.messages.length, before);
  });
}
