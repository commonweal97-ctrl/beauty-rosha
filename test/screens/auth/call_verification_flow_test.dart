import 'dart:convert';

import 'package:beauty_rosha/screens/auth/call_verification_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// Управляемый мок: карта path -> ответ (или функция).
http.Client _mock({
  Map<String, http.Response Function(http.Request)>? routes,
  http.Response Function(http.Request)? fallback,
}) {
  return MockClient((req) async {
    final p = req.url.path;
    if (routes != null) {
      for (final e in routes.entries) {
        if (p.contains(e.key)) return e.value(req);
      }
    }
    if (fallback != null) return fallback(req);
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required int userId,
  bool isRegistration = false,
  FakeAuth? auth,
}) async {
  await tester.pumpWidget(
    pumpCallVerification(
      CallVerificationScreen(
        phone: '+79001234567',
        userId: userId,
        isRegistration: isRegistration,
        email: 'a@b.c',
        firstName: 'Иван',
        lastName: 'Иванов',
      ),
      auth: auth,
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    ApiService.clearCache();
    ApiService.resetCookiesLoading();
    await ApiService.clearSession();
  });
  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    ApiService.setClient(http.Client());
  });

  testWidgets('A. _callNumber: тап -> call-verification + оверлей', (
    tester,
  ) async {
    var called = false;
    ApiService.setClient(
      _mock(
        routes: {
          '/api/auth/check-call-verification': (_) =>
              _json({'success': true, 'verified': false}),
          '/api/auth/call-verification': (_) {
            called = true;
            return _json({'success': true, 'data': <String, dynamic>{}});
          },
        },
      ),
    );
    await _pump(tester, userId: 1);
    await tester.tap(find.text('Позвонить'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(called, isTrue);
    expect(find.text('Проверяем ваш номер'), findsOneWidget);
    expect(find.text('00:30'), findsOneWidget);
    // доигрываем таймеры (правило 113)
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('B. _checkVerification success -> login-by-call -> setLoggedIn', (
    tester,
  ) async {
    final auth = FakeAuth();
    var loginCalled = false;
    ApiService.setClient(
      _mock(
        routes: {
          '/api/auth/check-call-verification': (_) =>
              _json({'success': true, 'verified': true}),
          '/api/auth/check': (_) => _json({
            'success': true,
            'data': {
              'exists': true,
              'user_id': 42,
              'user_name': 'Иван',
              'user_email': 'a@b.c',
            },
          }),
          '/api/auth/login-by-call': (_) {
            loginCalled = true;
            return _json({'success': true, 'remember_token': 'tok-1'});
          },
        },
      ),
    );
    await _pump(tester, userId: 1, auth: auth);
    // 3с — первый тик _checkTimer
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 100));
    expect(loginCalled, isTrue);
    expect(auth.isLoggedIn, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets(
    'C. _performLogin: exists=false -> ошибка «Пользователь не найден»',
    (tester) async {
      ApiService.setClient(
        _mock(
          routes: {
            '/api/auth/check-call-verification': (_) =>
                _json({'success': true, 'verified': true}),
            '/api/auth/check': (_) => _json({
              'success': true,
              'data': {'exists': false},
            }),
          },
        ),
      );
      await _pump(tester, userId: 1);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Пользователь не найден'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    },
  );

  testWidgets('D. _registerByCall success -> setLoggedIn', (tester) async {
    final auth = FakeAuth();
    ApiService.setClient(
      _mock(
        routes: {
          '/api/auth/check-call-verification': (_) =>
              _json({'success': true, 'verified': true}),
          '/api/auth/register-by-call': (_) => _json({
            'success': true,
            'remember_token': 'tok-reg',
            'data': {
              'user_id': 77,
              'user': {'name': 'Иван Иванов', 'email': 'a@b.c'},
            },
          }),
        },
      ),
    );
    await _pump(tester, userId: 1, isRegistration: true, auth: auth);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 100));
    expect(auth.isLoggedIn, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('E. _registerByCall: data=null -> ошибка регистрации', (
    tester,
  ) async {
    ApiService.setClient(
      _mock(
        routes: {
          '/api/auth/check-call-verification': (_) =>
              _json({'success': true, 'verified': true}),
          '/api/auth/register-by-call': (_) =>
              _json({'success': true, 'remember_token': ''}),
        },
      ),
    );
    await _pump(tester, userId: 1, isRegistration: true);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Ошибка регистрации'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets(
    'F. таймер ожидания: 300с -> _isWaiting=false (текст пропадает)',
    (tester) async {
      ApiService.setClient(
        _mock(
          routes: {
            '/api/auth/check-call-verification': (_) =>
                _json({'success': true, 'verified': false}),
          },
        ),
      );
      await _pump(tester, userId: 1);
      expect(find.textContaining('Ожидание звонка'), findsOneWidget);
      // 300с отсчёта (шаг 1с) — прокручиваем
      await tester.pump(const Duration(seconds: 301));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Ожидание звонка'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    },
  );

  testWidgets('G. dispose: таймеры отменяются (нет !timersPending)', (
    tester,
  ) async {
    ApiService.setClient(
      _mock(
        routes: {
          '/api/auth/check-call-verification': (_) =>
              _json({'success': true, 'verified': false}),
        },
      ),
    );
    await _pump(tester, userId: 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });
}
