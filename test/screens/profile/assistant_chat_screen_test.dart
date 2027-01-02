import 'dart:convert';

import 'package:beauty_rosha/screens/profile/assistant_chat_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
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
          'hint': 'Подсказка',
          'disclaimer': 'Дисклеймер',
        },
      });
    }
    if (p == '/api/assistant/chat') {
      return _json({
        'success': true,
        'data': {'text': 'Ответ', 'products': <dynamic>[]},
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

  testWidgets('рендер: загрузка -> greeting + disclaimer', (tester) async {
    await tester.pumpWidget(pumpApp(const AssistantChatScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Привет с сервера'), findsOneWidget);
    expect(find.text('Дисклеймер'), findsOneWidget);
  });

  testWidgets('отправка: ввод + tap send -> Ответ', (tester) async {
    await tester.pumpWidget(pumpApp(const AssistantChatScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'привет');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Ответ'), findsOneWidget);
  });
}
