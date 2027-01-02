import 'dart:convert';

import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/assistant_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

http.Client _mock({int chatStatus = 200, int historyStatus = 200}) {
  return MockClient((req) async {
    final p = req.url.path;
    if (p == '/api/assistant/chat') {
      if (chatStatus != 200) return _json({'success': false}, chatStatus);
      return _json({
        'success': true,
        'data': {
          'text': 'Нашла подходящие товары',
          'products': [
            {'id': 1, 'name': 'База', 'slug': 'baza', 'price': 100},
          ],
          'tool': 'searchProducts',
          'session_id': 's1',
          'trace_id': 't1',
        },
      });
    }
    if (p == '/api/assistant/history') {
      if (historyStatus != 200) return _json({'success': false}, historyStatus);
      return _json({
        'success': true,
        'data': {
          'messages': <dynamic>[],
          'session_id': 's1',
          'greeting': 'Привет!',
          'hint': 'Например',
          'disclaimer': 'Дисклеймер',
        },
      });
    }
    return _json({'success': true});
  });
}

void main() {
  setUp(() {
    ApiService.resetCookiesLoading();
    ApiService.clearCache();
    ApiService.client = _mock();
  });
  tearDown(() => ApiService.resetClient);

  test('chat 200 -> success (text/products)', () async {
    final r = await AssistantService.chat('привет', 's1');
    expect(r.isSuccess, isTrue);
    final d = r.valueOrNull!;
    expect(d['text'], 'Нашла подходящие товары');
    expect((d['products'] as List).length, 1);
  });

  test('chat 429 -> failure', () async {
    ApiService.client = _mock(chatStatus: 429);
    final r = await AssistantService.chat('привет', 's1');
    expect(r.isFailure, isTrue);
  });

  test('chat 503 -> failure', () async {
    ApiService.client = _mock(chatStatus: 503);
    final r = await AssistantService.chat('привет', 's1');
    expect(r.isFailure, isTrue);
  });

  test('history 200 -> greeting/hint/disclaimer', () async {
    final r = await AssistantService.history(sessionId: 's1');
    expect(r.isSuccess, isTrue);
    final d = r.valueOrNull!;
    expect(d['greeting'], 'Привет!');
    expect(d['hint'], 'Например');
    expect(d['disclaimer'], 'Дисклеймер');
  });

  test('history (auth, без session_id) -> 200', () async {
    final r = await AssistantService.history();
    expect(r.isSuccess, isTrue);
  });
}
