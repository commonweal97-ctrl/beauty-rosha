// test/screens/checkout/services/address_suggest_service_test.dart
// Правило 120: сервер — источник зоны; клиент НЕ фильтрует.
// Правило 100: AddressSuggestService — единая точка (debounce 500ms).
import 'dart:async';

import 'package:beauty_rosha/screens/checkout/services/address_suggest_service.dart';
import 'package:beauty_rosha/services/dadata_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AddressSuggestService.resetForTest();
    DadataService.resetClient();
  });

  tearDown(() {
    AddressSuggestService.resetForTest();
    DadataService.resetClient();
  });

  test('1. query < 3 -> пусто (без HTTP)', () async {
    var calls = 0;
    DadataService.setClient(
      MockClient((req) async {
        calls++;
        return http.Response('{"success":true,"data":[]}', 200);
      }),
    );

    final result = await AddressSuggestService.suggest('Бр');
    expect(result, isEmpty);
    expect(calls, 0, reason: 'короткий запрос не должен идти в сеть');
  });

  test('2. debounce 500ms: 3 быстрых вызова -> 1 HTTP (последний)', () async {
    var calls = 0;
    String? lastQuery;
    DadataService.setClient(
      MockClient((req) async {
        calls++;
        lastQuery = req.url.queryParameters['q'];
        return http.Response(
          '{"success":true,"data":[{"value":"Брянск, Ленина 1","city":"Брянск"}]}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    // 3 вызова подряд — debounce должен оставить только последний
    final f1 = AddressSuggestService.suggest('Бря');
    final f2 = AddressSuggestService.suggest('Брян');
    final f3 = AddressSuggestService.suggest('Брянск');

    // Отменённые (f1, f2) -> пусто (cancel in-flight)
    final r1 = await f1;
    final r2 = await f2;
    expect(r1, isEmpty, reason: 'f1 отменён новым вызовом');
    expect(r2, isEmpty, reason: 'f2 отменён новым вызовом');

    // Последний — после debounce 500ms
    final r3 = await f3;
    expect(r3, isNotEmpty);
    expect(calls, 1, reason: 'debounce: только 1 HTTP');
    expect(lastQuery, 'Брянск');
  });

  test('3. cancel in-flight: новый вызов до завершения -> старый пуст', () async {
    var calls = 0;
    final completer = Completer<http.Response>();
    DadataService.setClient(
      MockClient((req) async {
        calls++;
        return completer.future;
      }),
    );

    final f1 = AddressSuggestService.suggest('Брянск');
    // Ждём debounce 500ms (f1 отправит HTTP)
    await Future<void>.delayed(const Duration(milliseconds: 550));
    // Новый вызов до завершения f1
    final f2 = AddressSuggestService.suggest('Брянск, Ленина');
    final r1 = await f1;
    expect(r1, isEmpty, reason: 'f1 отменён f2 (cancel in-flight)');

    // Завершаем HTTP для f2
    completer.complete(
      http.Response(
        '{"success":true,"data":[{"value":"Брянск, Ленина 1","city":"Брянск"}]}',
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    final r2 = await f2;
    expect(r2, isNotEmpty);
    expect(calls, greaterThanOrEqualTo(1));
  });

  test('4. resetForTest сбрасывает in-flight', () async {
    DadataService.setClient(
      MockClient(
        (req) async => http.Response('{"success":true,"data":[]}', 200),
      ),
    );

    final f = AddressSuggestService.suggest('Брянск');
    AddressSuggestService.resetForTest();
    final r = await f;
    expect(r, isEmpty);
  });
}
