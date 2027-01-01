// SC-07: бонусы — баланс / история / сроки (Flutter) — integration-тест.
//
// Сценарий «как пользователь» на реальных виджетах профиля (BonusAndCardBlock +
// BonusHistoryPopup) и реальном BonusProvider:
//   Given: авторизованный пользователь (remember_token в ApiSession) с бонусами
//          (баланс 250 = партия 200 «сгорит через 5 дней» + партия 50 «за
//          отзыв») и отдельно пользователь без бонусов.
//   When:  профиль → карточка «Бонусы» (тап) → попап «История бонусов».
//   Then:  GET /api/bonus/balance → баланс 250 и bonus_rate (Ozon-way:
//          presentation с бэкенда); GET /api/bonus/expiring → «200 сгорят …»,
//          «Сгорят скоро»; GET /api/bonus/history?page=1&limit=20 → +50 «Бонус
//          за отзыв», +200 «Начисление за заказ #…», «Заказ #…»; у пользователя
//          без бонусов — баланс 0, пустая история «Пока нет операций»; для
//          BYN — курс 1 бонус = 0.04 BYN / «4 копейки» (bonus_amount в валюте,
//          правило 74).
//
// Бэкенд-контракт (SSOT: app/Controllers/Api/BonusController.php):
//   GET /api/bonus/balance  → {success:true, data:{points, bonus_rate}}
//   GET /api/bonus/history  → {success:true, data:{items[], total, page,
//                                                   has_more}}
//   GET /api/bonus/expiring → {success:true, data:{total_balance, batches[],
//                                                   total_expiring_soon}}
//
// ВАЖНО: на устройстве/симуляторе нет доступа к БД бэкенда, поэтому HTTP-слой
// подменён MockClient'ом (контракт ответов 1:1 с BonusController /
// BonusQueryService). Серверная часть (seed bonus_points/bonus_batches/
// bonus_history, идемпотентность начисления/списания, FIFO, инвариант
// points == SUM(active remaining_amount)) проверяется live-тестом
// tests/e2e/sc07_live.php и web-сценарием SC-07.
//
// Запуск (Mac, симулятор iOS / эмулятор Android):
//   flutter test integration_test/sc_07_bonuses_test.dart

import 'dart:convert';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/screens/profile/profile_helpers.dart';
import 'package:beauty_rosha/screens/profile/widgets/profile_blocks.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/bonus_history_popup.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _token = 'sc07-seed-remember-token';

const Map<String, dynamic> _rubRate = <String, dynamic>{
  'amount': 1.0,
  'currency': 'RUB',
  'decimals': 0,
  'symbol': '₽',
  'formatted': '1 ₽',
  'label': '1 бонус = 1 ₽',
  'subunit_label': null,
  'display_label': '1 бонус = 1 ₽',
};

const Map<String, dynamic> _bynRate = <String, dynamic>{
  'amount': 0.04,
  'currency': 'BYN',
  'decimals': 2,
  'symbol': 'BYN',
  'formatted': '0.04 BYN',
  'label': '1 бонус = 0.04 BYN',
  'subunit_label': '4 копейки',
  'display_label': '1 бонус ≈ 4 копейки',
};

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: const <String, String>{'content-type': 'application/json'},
);

/// Мок бэкенда по контракту BonusController (GET balance/history/expiring).
class _Sc07Backend {
  _Sc07Backend({
    required this.balance,
    required this.history,
    required this.expiring,
    this.rate = _rubRate,
  });

  final int balance;
  final List<Map<String, dynamic>> history;
  final List<Map<String, dynamic>> expiring;
  final Map<String, dynamic> rate;

  final List<Uri> requests = <Uri>[];
  final List<String> cookies = <String>[];

  MockClient client() {
    return MockClient((http.Request req) async {
      requests.add(req.url);
      final cookie = req.headers['cookie'] ?? req.headers['Cookie'] ?? '';
      cookies.add(cookie);

      if (req.method == 'GET' && req.url.path == '/api/bonus/balance') {
        return _json(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{'points': balance, 'bonus_rate': rate},
        });
      }

      if (req.method == 'GET' && req.url.path == '/api/bonus/expiring') {
        var soon = 0;
        for (final batch in expiring) {
          final daysLeft = batch['days_left'];
          if (daysLeft is int && daysLeft <= 14) {
            soon += (batch['amount'] as int?) ?? 0;
          }
        }
        return _json(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'total_balance': balance,
            'batches': expiring,
            'total_expiring_soon': soon,
          },
        });
      }

      if (req.method == 'GET' && req.url.path == '/api/bonus/history') {
        final page = int.tryParse(req.url.queryParameters['page'] ?? '') ?? 1;
        final limit =
            int.tryParse(req.url.queryParameters['limit'] ?? '') ?? 20;
        final start = (page - 1) * limit;
        final end = (start + limit) > history.length
            ? history.length
            : start + limit;
        final items = start >= history.length
            ? <Map<String, dynamic>>[]
            : history.sublist(start, end);
        return _json(<String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'items': items,
            'total': history.length,
            'page': page,
            'has_more': start + items.length < history.length,
          },
        });
      }

      return _json(<String, dynamic>{
        'success': false,
        'message': 'unexpected ${req.method} ${req.url.path}',
      }, 404);
    });
  }
}

_Sc07Backend _withBonusesBackend() {
  final now = DateTime.now();
  final recent = now.subtract(const Duration(hours: 1)).toIso8601String();
  final old = now.subtract(const Duration(days: 10)).toIso8601String();
  final soonExpires = now.add(const Duration(days: 5)).toIso8601String();
  final laterExpires = now.add(const Duration(days: 40)).toIso8601String();
  return _Sc07Backend(
    balance: 250,
    history: <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 2,
        'amount': 50,
        'reason': 'Бонус за отзыв',
        'order_id': null,
        'created_at': recent,
      },
      <String, dynamic>{
        'id': 1,
        'amount': 200,
        'reason': 'Начисление за заказ #1000001',
        'order_id': 1000001,
        'created_at': old,
      },
    ],
    expiring: <Map<String, dynamic>>[
      <String, dynamic>{
        'batch_id': 11,
        'amount': 200,
        'earned_at': old,
        'expires_at': soonExpires,
        'days_left': 5,
        'reason': 'Начисление за заказ #1000001',
      },
      <String, dynamic>{
        'batch_id': 12,
        'amount': 50,
        'earned_at': recent,
        'expires_at': laterExpires,
        'days_left': 40,
        'reason': 'Бонус за отзыв',
      },
    ],
  );
}

/// Реальный BonusProvider, но с безопасной доставкой уведомлений.
///
/// [BonusHistoryPopup] в `initState` синхронно вызывает `loadHistory()` /
/// `loadExpiringBatches()`, а те сразу делают `notifyListeners()`.
/// В debug-режиме это даёт «setState() or markNeedsBuild() called during build»
/// на провайдере
/// (в release фреймворк просто откладывает перестройку до конца кадра).
/// Чтобы тест в debug не падал на фреймворковом ассерте, уведомления,
/// пришедшие во время build-фазы, доставляем после кадра — семантика release.
class _Sc07BonusProvider extends BonusProvider {
  @override
  void notifyListeners() {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        super.notifyListeners();
      });
      return;
    }
    super.notifyListeners();
  }
}

/// Ждёт выполнения условия (реальные HTTP-фьючерсы MockClient + кадры).
Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  int maxPumps = 60,
}) async {
  for (var i = 0; i < maxPumps; i++) {
    if (condition()) {
      await tester.pump();
      return;
    }
    await tester.pump(const Duration(milliseconds: 25));
  }
}

ThemeData _testTheme() {
  return ThemeData(
    useMaterial3: true,
    extensions: const <ThemeExtension<AppColors>>[AppColors.light],
  );
}

/// Хост «профиль»: реальный бонусный блок + попап истории.
Widget _host(BonusProvider bonus) {
  return ChangeNotifierProvider<BonusProvider>.value(
    value: bonus,
    child: MaterialApp(
      theme: _testTheme(),
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) {
            final bp = context.watch<BonusProvider>();
            return Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: <Widget>[
                  BonusAndCardBlock(
                    isLoading: false,
                    bonusText: '${bp.balance}',
                    expiringText: profileExpiringText(bp.expiringBatches),
                    expiringVisible: bp.expiringBatches.isNotEmpty,
                    cardChild: const SizedBox(width: 64, height: 64),
                    onTapBonus: () => BonusHistoryPopup.show(context),
                    onTapCard: () {},
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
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

  testWidgets('SC-07: профиль → Бонусы → баланс, сроки, история (с бонусами)', (
    WidgetTester tester,
  ) async {
    final backend = _withBonusesBackend();
    ApiService.client = backend.client();
    final bonus = _Sc07BonusProvider();

    await tester.pumpWidget(_host(bonus));
    await bonus.loadBalance(forceRefresh: true);
    await _pumpUntil(tester, () => bonus.totalExpiringSoon == 200);
    await tester.pumpAndSettle();

    // Then: баланс и сроки загружены с API, cookie авторизации передан.
    expect(bonus.isLoaded, isTrue);
    expect(bonus.balance, 250);
    expect(bonus.bonusRate, isNotNull);
    expect(bonus.bonusRate!.currency, 'RUB');
    expect(bonus.bonusRate!.label, '1 бонус = 1 ₽');
    expect(bonus.totalExpiringSoon, 200);
    expect(backend.requests.any((u) => u.path == '/api/bonus/balance'), isTrue);
    expect(
      backend.requests.any((u) => u.path == '/api/bonus/expiring'),
      isTrue,
    );
    expect(backend.cookies, isNotEmpty);
    expect(
      backend.cookies.every((c) => c.contains('remember_token=$_token')),
      isTrue,
    );

    // Then (UI): карточка «Бонусы» показывает 250 и «200 сгорят …».
    expect(find.text('250'), findsOneWidget);
    expect(find.text('Бонусы'), findsOneWidget);
    expect(find.textContaining('200 сгорят'), findsOneWidget);

    // When: тап по карточке бонусов → попап истории.
    await tester.tap(find.text('250'));
    await _pumpUntil(
      tester,
      () => !bonus.isHistoryLoading && bonus.history.isNotEmpty,
    );
    await tester.pumpAndSettle();

    // Then (UI попапа): заголовок, счётчик операций, история и сроки.
    expect(find.text('История бонусов'), findsOneWidget);
    expect(find.text('2 операции'), findsOneWidget);
    expect(find.text('Бонус за отзыв'), findsOneWidget);
    expect(find.text('Начисление за заказ #1000001'), findsOneWidget);
    expect(find.text('+50'), findsOneWidget);
    expect(find.text('+200'), findsOneWidget);
    expect(find.text('Заказ #1000001'), findsOneWidget);
    expect(find.text('Сгорят скоро'), findsOneWidget);
    expect(find.text('200 бонусов'), findsOneWidget);
    expect(find.text('50 бонусов'), findsOneWidget);

    final historyRequests = backend.requests
        .where((u) => u.path == '/api/bonus/history')
        .toList();
    expect(historyRequests, isNotEmpty);
    expect(historyRequests.first.queryParameters['page'], '1');
    expect(historyRequests.first.queryParameters['limit'], '20');
  });

  testWidgets('SC-07: пользователь без бонусов — баланс 0 и пустая история', (
    WidgetTester tester,
  ) async {
    final backend = _Sc07Backend(
      balance: 0,
      history: <Map<String, dynamic>>[],
      expiring: <Map<String, dynamic>>[],
    );
    ApiService.client = backend.client();
    final bonus = _Sc07BonusProvider();

    await tester.pumpWidget(_host(bonus));
    await bonus.loadBalance(forceRefresh: true);
    await _pumpUntil(tester, () => !bonus.isExpiringLoading);
    await tester.pumpAndSettle();

    expect(bonus.isLoaded, isTrue);
    expect(bonus.balance, 0);
    expect(bonus.bonusRate?.currency, 'RUB');
    expect(bonus.expiringBatches, isEmpty);
    expect(bonus.totalExpiringSoon, 0);
    expect(find.text('0'), findsOneWidget);
    expect(find.textContaining('сгорят'), findsNothing);

    await tester.tap(find.text('0'));
    await _pumpUntil(
      tester,
      () =>
          backend.requests.any((u) => u.path == '/api/bonus/history') &&
          !bonus.isHistoryLoading,
    );
    await tester.pumpAndSettle();

    expect(find.text('История бонусов'), findsOneWidget);
    expect(find.text('Пока нет операций'), findsOneWidget);
    expect(find.text('Совершайте покупки и получайте бонусы'), findsOneWidget);
    // Счётчик операций в шапке не показывается при total == 0.
    expect(find.text('0 операций'), findsNothing);
    expect(bonus.totalHistory, 0);
    expect(bonus.history, isEmpty);
    expect(backend.requests.any((u) => u.path == '/api/bonus/history'), isTrue);
  });

  testWidgets('SC-07: BYN — курс 1 бонус = 0.04 BYN (presentation с бэкенда)', (
    WidgetTester tester,
  ) async {
    final backend = _Sc07Backend(
      balance: 350,
      history: <Map<String, dynamic>>[],
      expiring: <Map<String, dynamic>>[],
      rate: _bynRate,
    );
    ApiService.client = backend.client();
    final bonus = _Sc07BonusProvider();

    await tester.pumpWidget(_host(bonus));
    await bonus.loadBalance(forceRefresh: true);
    await _pumpUntil(tester, () => !bonus.isExpiringLoading);
    await tester.pumpAndSettle();

    expect(bonus.balance, 350);
    expect(bonus.bonusRate, isNotNull);
    expect(bonus.bonusRate!.currency, 'BYN');
    expect(bonus.bonusRate!.amount, 0.04);
    expect(bonus.bonusRate!.decimals, 2);
    expect(bonus.bonusRate!.label, '1 бонус = 0.04 BYN');
    expect(bonus.bonusRate!.subunitLabel, '4 копейки');
    expect(bonus.bonusRate!.displayLabel, '1 бонус ≈ 4 копейки');
    expect(find.text('350'), findsOneWidget);
  });
}
