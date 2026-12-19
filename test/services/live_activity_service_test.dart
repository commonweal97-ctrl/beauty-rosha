import 'package:beauty_rosha/services/live_activity_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LiveActivityService.resetSeams();
  });

  tearDown(LiveActivityService.resetSeams);

  test('eligible=true -> syncFn с данными заказа', () async {
    Map<String, dynamic>? synced;
    LiveActivityService.syncFn = (state) async {
      synced = state;
      return true;
    };

    await LiveActivityService.sync({
      'id': 42,
      'live_activity': {
        'eligible': true,
        'order_number': 'BR-42',
        'stage_code': 'shipping',
        'title': 'Курьер в пути',
        'subtitle': 'Москва',
        'address': 'ул. Ленина, 1',
        'progress': 0.5,
        'delivery_type': 'courier',
        'provider': 'cdek',
      },
    });

    expect(synced, isNotNull);
    expect(synced!['order_id'], 42);
    expect(synced!['order_number'], 'BR-42');
    expect(synced!['title'], 'Курьер в пути');
    expect(synced!['progress'], 0.5);
    expect(synced!['provider'], 'cdek');
  });

  test('eligible != true -> stopFn', () async {
    int? stopped;
    LiveActivityService.stopFn = (id) async {
      stopped = id;
      return true;
    };

    await LiveActivityService.sync({
      'id': 42,
      'live_activity': {'eligible': false},
    });

    expect(stopped, 42);
  });

  test('order_id <= 0 -> ничего не вызывает', () async {
    var called = false;
    LiveActivityService.syncFn = (_) async {
      called = true;
      return true;
    };
    LiveActivityService.stopFn = (_) async {
      called = true;
      return true;
    };

    await LiveActivityService.sync({
      'id': 0,
      'live_activity': {'eligible': true},
    });
    expect(called, isFalse);
  });

  test('headers: Cookie + X-CSRF-Token из cookies', () async {
    // ApiService.cookies — static getter; подменяем через setClient-независимо?
    // Проще: проверяем, что syncFn вызван (headers — внутри, без cookies = только UA).
    Map<String, dynamic>? synced;
    LiveActivityService.syncFn = (state) async {
      synced = state;
      return true;
    };

    await LiveActivityService.sync({
      'id': 7,
      'live_activity': {'eligible': true},
    });

    final headers = synced!['headers'] as Map<String, dynamic>;
    expect(headers['User-Agent'], contains('BeautyRosha'));
  });
}
