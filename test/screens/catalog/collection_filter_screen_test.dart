import 'dart:convert';

import 'package:beauty_rosha/screens/catalog/collection_filter_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code);

void _mockCollections(List<String> names) {
  ApiService.setClient(
    MockClient((req) async {
      if (req.url.path == '/api/filters/collections') {
        return _json({
          'success': true,
          'data': names.map((n) => {'name': n}).toList(),
        });
      }
      return _json({'success': true, 'data': <dynamic>[]});
    }),
  );
}

Widget _wrap({String? selected}) => pumpApp(
  SizedBox(height: 800, child: CollectionFilterScreen(selected: selected)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
  });

  tearDown(() {
    ApiService.resetClient();
    ApiService.clearCache();
  });

  testWidgets('рендер: заголовок, поиск, Все коллекции, список', (
    tester,
  ) async {
    _mockCollections(['Murena', 'Moon Nails']);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(find.text('Коллекция'), findsOneWidget);
    expect(find.text('Поиск коллекции...'), findsOneWidget);
    expect(find.text('Все коллекции'), findsOneWidget);
    expect(find.text('Murena'), findsOneWidget);
    expect(find.text('Moon Nails'), findsOneWidget);
    expect(find.text('Применить'), findsOneWidget);
    expect(find.text('Сбросить'), findsOneWidget);
  });

  testWidgets('пусто -> «Коллекции не найдены»', (tester) async {
    _mockCollections([]);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(find.text('Коллекции не найдены'), findsOneWidget);
  });

  testWidgets('поиск фильтрует список', (tester) async {
    _mockCollections(['Murena', 'Moon Nails', 'Other']);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'moon');
    await tester.pump();

    expect(find.text('Moon Nails'), findsOneWidget);
    expect(find.text('Murena'), findsNothing);
    expect(find.text('Other'), findsNothing);
  });

  testWidgets('выбор коллекции -> check + Применить -> pop(selected)', (
    tester,
  ) async {
    _mockCollections(['Murena', 'Moon Nails']);
    String? result;
    await tester.pumpWidget(
      pumpApp(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              result = await Navigator.push<String?>(
                context,
                MaterialPageRoute<String?>(
                  builder: (_) => const CollectionFilterScreen(),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Murena'));
    await tester.pump();
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('Применить'));
    await tester.pumpAndSettle();

    expect(result, 'Murena');
  });

  testWidgets('Сбросить -> выбор null, Применить -> pop("")', (tester) async {
    _mockCollections(['Murena']);
    String? result = 'x';
    await tester.pumpWidget(
      pumpApp(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              result = await Navigator.push<String?>(
                context,
                MaterialPageRoute<String?>(
                  builder: (_) => const CollectionFilterScreen(),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Murena'));
    await tester.pump();
    await tester.tap(find.text('Сбросить'));
    await tester.pump();

    await tester.tap(find.text('Применить'));
    await tester.pumpAndSettle();

    expect(result, '');
  });

  testWidgets('selected предзаполнен -> check на нём', (tester) async {
    _mockCollections(['Murena', 'Moon Nails']);
    await tester.pumpWidget(_wrap(selected: 'Moon Nails'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check), findsOneWidget);
  });
}
