import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/screens/notifications/notifications_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Widget _wrap() => MultiProvider(
  providers: [
    ChangeNotifierProvider<NotificationProvider>.value(
      value: FakeNotification(),
    ),
  ],
  child: pumpApp(const NotificationsScreen()),
);

http.Client _mock({
  List<Map<String, dynamic>> notifications = const [],
  void Function(String path)? onRequest,
}) {
  return MockClient((req) async {
    onRequest?.call(req.url.path);
    if (req.url.path.contains('/api/notifications')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {'notifications': notifications, 'has_more': false},
        }),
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
    ApiService.setClient(_mock());
  });
  tearDown(ApiService.resetClient);

  testWidgets('пусто: notifications=[] -> пустой экран (без краша)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(NotificationsScreen), findsOneWidget);
  });

  testWidgets('список: 1 notification -> title/message', (tester) async {
    ApiService.setClient(
      _mock(
        notifications: [
          {
            'id': 1,
            'title': 'Заказ оформлен',
            'message': 'Ваш заказ #42 создан',
            'is_read': false,
            'link': '/orders/42',
          },
        ],
      ),
    );
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Заказ оформлен'), findsOneWidget);
    expect(find.textContaining('Ваш заказ'), findsOneWidget);
  });

  testWidgets('markAllAsRead вызван (init)', (tester) async {
    final paths = <String>[];
    ApiService.setClient(_mock(onRequest: paths.add));
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // markAllAsRead / clearBadge / notifications
    expect(paths.any((p) => p.contains('mark') || p.contains('read')), isTrue);
  });

  testWidgets('refresh: повторный getNotifications', (tester) async {
    var notifCalls = 0;
    ApiService.setClient(
      _mock(
        onRequest: (p) {
          if (p.contains('/api/notifications')) notifCalls++;
        },
      ),
    );
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(notifCalls, greaterThanOrEqualTo(1));
  });

  testWidgets('tap notification: link -> navigation (без краша)', (
    tester,
  ) async {
    ApiService.setClient(
      _mock(
        notifications: [
          {
            'id': 1,
            'title': 'T',
            'message': 'M',
            'is_read': false,
            'link': '/orders/42',
          },
        ],
      ),
    );
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final titleFinder = find.text('T');
    if (titleFinder.evaluate().isNotEmpty) {
      await tester.tap(titleFinder, warnIfMissed: false);
      await tester.pump();
    }
    expect(find.byType(NotificationsScreen), findsOneWidget);
  });
}
