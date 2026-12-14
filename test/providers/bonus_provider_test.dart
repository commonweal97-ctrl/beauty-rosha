import 'package:beauty_rosha/core/result.dart';
import 'package:beauty_rosha/core/api_error.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    ApiService.clearCache();
  });

  tearDown(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });

  void mockJson(String body, {bool fail = false}) {
    ApiService.setClient(
      MockClient((req) async {
        if (fail) {
          return http.Response(
            '{"success":false}',
            500,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          body,
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  }

  test('getters: по умолчанию balance=0, not loaded', () {
    final p = BonusProvider();
    expect(p.balance, 0);
    expect(p.isLoaded, isFalse);
    expect(p.isLoading, isFalse);
    expect(p.expiringBatches, isEmpty);
  });

  test('loadBalance: API → points=100', () async {
    mockJson('{"success":true,"data":{"points":100}}');
    final p = BonusProvider();
    await p.loadBalance();
    expect(p.balance, 100);
    expect(p.isLoaded, isTrue);
    expect(p.isLoading, isFalse);
  });

  test('loadBalance: failure → fallback 0, не краш', () async {
    mockJson('', fail: true);
    final p = BonusProvider();
    await p.loadBalance();
    expect(p.balance, 0);
    expect(p.isLoading, isFalse);
  });

  test('loadBalance: кэш (forceRefresh=false) → из cache', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('cached_bonus_balance', 77);
    await prefs.setInt(
      'cached_bonus_balance_time',
      DateTime.now().millisecondsSinceEpoch,
    );
    final p = BonusProvider();
    await p.loadBalance();
    expect(p.balance, 77);
  });

  test('loadExpiringBatches: batches + soon', () async {
    mockJson(
      '{"success":true,"data":{"batches":[{"points":50,"date":"2026-01-01"}],"total_expiring_soon":50}}',
    );
    final p = BonusProvider();
    await p.loadExpiringBatches();
    expect(p.expiringBatches.length, 1);
    expect(p.totalExpiringSoon, 50);
    expect(p.isExpiringLoading, isFalse);
  });

  test('setBalance: ручная установка', () {
    final p = BonusProvider();
    p.setBalance(42);
    expect(p.balance, 42);
    expect(p.isLoaded, isTrue);
  });
}

String _json(Map<String, dynamic> m) => m.toString().replaceAll("'", '"');
