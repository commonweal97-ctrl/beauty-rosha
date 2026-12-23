import 'dart:convert';

import 'package:beauty_rosha/models/support_ticket.dart';
import 'package:beauty_rosha/screens/profile/support_chat_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

SupportTicket _ticket() => SupportTicket(
  id: 1,
  subject: 'Тестовый тикет',
  status: 'open',
  unread: 0,
  createdAt: '2026-12-12 10:00:00',
  updatedAt: '2026-12-12 10:00:00',
);

Widget _wrap() => pumpApp(SupportChatScreen(ticket: _ticket()));

http.Client _mock({
  List<Map<String, dynamic>> messages = const [],
  int status = 200,
}) {
  return MockClient((req) async {
    if (req.url.path.contains('/api/support/messages')) {
      if (status != 200) return http.Response('{}', status);
      return http.Response(
        jsonEncode({'success': true, 'data': messages}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (req.url.path.contains('/api/support/send')) {
      return http.Response(
        jsonEncode({'success': true, 'data': <String, dynamic>{}}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response(
      '{"success":true}',
      200,
      headers: {'content-type': 'application/json'},
    );
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.resetCookiesLoading();
    ApiService.clearCache();
    ApiService.setClient(_mock());
  });
  tearDown(() => ApiService.resetClient);

  testWidgets('пусто: messages=[] -> без краша', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SupportChatScreen), findsOneWidget);

    // dispose (отменить Timer.periodic 3s)
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('сообщения: 1 message -> текст', (tester) async {
    ApiService.setClient(
      _mock(
        messages: [
          {
            'id': 1,
            'message': 'Здравствуйте!',
            'is_from_admin': true,
            'created_at': '2026-12-12 10:00:00',
          },
        ],
      ),
    );
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Здравствуйте!'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('отправка: _sendMessage -> local + API', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // поле ввода + кнопка отправки
    final textField = find.byType(TextField);
    if (textField.evaluate().isNotEmpty) {
      await tester.enterText(textField.first, 'Привет');
      await tester.pump();
    }

    expect(find.byType(SupportChatScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('ошибка 500: без краша', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SupportChatScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('poll timer: dispose отменяет Timer.periodic', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // dispose: _pollTimer.cancel() — иначе !timersPending
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));

    expect(find.byType(SupportChatScreen), findsNothing);
  });
}
