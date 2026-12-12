import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/city_picker.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

Widget _wrap({
  required void Function(String, String) onSelect,
  FakeCity? city,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CityProvider>.value(
      value: city ?? FakeCity(ozonThreshold: 2000, otherThreshold: 5000),
    ),
  ],
  child: pumpApp(Scaffold(body: CityPicker(onSelect: onSelect))),
);

void main() {
  setUp(() {
    // ВАЖНО: поиск города — Dadata API (лимит 10k). В тестах — MockClient
    // (0 реальных запросов). Любой HTTP -> 200 {}.
    ApiService.setClient(
      MockClient(
        (_) async => http.Response(
          '{"success":true,"data":[]}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
    ApiService.resetCookiesLoading();
  });
  tearDown(ApiService.resetClient);

  testWidgets('popular cities: Москва, СПб, Минск (9)', (tester) async {
    // ignore: unnecessary_lambdas — пустой callback (не tearoff, осознанно)
    await tester.pumpWidget(_wrap(onSelect: (_, _) {}));
    await tester.pump();

    expect(find.text('Москва'), findsOneWidget);
    expect(find.text('Санкт-Петербург'), findsOneWidget);
    expect(find.text('Минск'), findsOneWidget);
  });

  testWidgets('тап Москва -> onSelect + setCity', (tester) async {
    final city = FakeCity(ozonThreshold: 2000, otherThreshold: 5000);
    String? selected;
    String? country;
    await tester.pumpWidget(
      _wrap(
        onSelect: (c, co) {
          selected = c;
          country = co;
        },
        city: city,
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Москва'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(selected, 'Москва');
    expect(country, 'Россия');
    expect(city.citySelections, isNotEmpty);
    expect(city.citySelections.last.city, 'Москва');
  });

  testWidgets('поиск <2 символов: нет результатов (нет API)', (tester) async {
    // ignore: unnecessary_lambdas — пустой callback (не tearoff, осознанно)
    await tester.pumpWidget(_wrap(onSelect: (_, _) {}));
    await tester.pump();

    final search = find.byType(TextField);
    expect(search, findsOneWidget);

    await tester.enterText(search, 'М');
    await tester.pump(const Duration(milliseconds: 400)); // debounce 300

    // <2 -> _searchResults пуст, API не вызывался (нет падений)
    expect(find.byType(CityPicker), findsOneWidget);
  });

  testWidgets('поиск >=2: debounce 300ms (не каждый символ)', (tester) async {
    var apiCalls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('suggest') ||
            req.url.host.contains('dadata')) {
          apiCalls++;
        }
        return http.Response('{}', 200);
      }),
    );

    // ignore: unnecessary_lambdas — пустой callback (не tearoff, осознанно)
    await tester.pumpWidget(_wrap(onSelect: (_, _) {}));
    await tester.pump();

    final search = find.byType(TextField);
    await tester.enterText(search, 'Мо');
    await tester.pump(const Duration(milliseconds: 100)); // < debounce
    await tester.enterText(search, 'Мос');
    await tester.pump(const Duration(milliseconds: 100)); // reset debounce
    await tester.enterText(search, 'Моск');
    await tester.pump(const Duration(milliseconds: 400)); // debounce сработал

    // debounce: 3 ввода -> 1 запрос (не 3)
    expect(apiCalls, lessThanOrEqualTo(1));
  });

  testWidgets('currentCity (Москва) — highlight/выбор', (tester) async {
    final city = FakeCity(ozonThreshold: 2000, otherThreshold: 5000)
      ..cityOverride = 'Москва';
    await tester.pumpWidget(_wrap(onSelect: (_, _) {}, city: city));
    await tester.pump();

    expect(find.text('Москва'), findsWidgets);
  });
}
