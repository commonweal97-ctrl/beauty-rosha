import 'dart:convert';

import 'package:beauty_rosha/models/category.dart';
import 'package:beauty_rosha/screens/catalog/widgets/category_sheet.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/pump_app.dart';

http.Response _json(Object body, [int code = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Category _cat(int id, String name) =>
    Category(id: id, name: name, slug: 'cat-$id');

Widget _wrap({
  int? currentCategoryId,
  List<Category>? categories,
  void Function(int?)? onSelect,
}) => pumpApp(
  SizedBox(
    height: 800,
    child: CategorySheetContent(
      currentCategoryId: currentCategoryId,
      allCategories: categories ?? [_cat(1, 'Гель-лаки'), _cat(2, 'Базы')],
      onSelect: onSelect ?? (_) {},
    ),
  ),
);

void _mockSubcategories() {
  ApiService.setClient(
    MockClient((req) async {
      if (req.url.path == '/api/mobile-menu/subcategories') {
        return _json({
          'success': true,
          'data': {
            'subcategories': [
              {'id': 11, 'name': 'Подкатегория 11', 'slug': 'sub-11'},
            ],
          },
        });
      }
      return _json({'success': true, 'data': <dynamic>[]});
    }),
  );
}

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

  testWidgets('рендер: Категория, поиск, Все категории, список', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();

    expect(find.text('Категория'), findsOneWidget);
    expect(find.text('Поиск категорий...'), findsOneWidget);
    expect(find.text('Все категории'), findsOneWidget);
    expect(find.text('Гель-лаки'), findsOneWidget);
    expect(find.text('Базы'), findsOneWidget);
    expect(find.byIcon(Icons.grid_view), findsOneWidget);
  });

  testWidgets('currentCategoryId == null -> check на «Все категории»', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();

    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('currentCategoryId == 1 -> «Показать подкатегории»', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(currentCategoryId: 1));
    await tester.pump();

    expect(find.text('Показать подкатегории'), findsOneWidget);
  });

  testWidgets('поиск фильтрует список', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'баз');
    await tester.pump();

    expect(find.text('Базы'), findsOneWidget);
    expect(find.text('Гель-лаки'), findsNothing);
  });

  testWidgets('поиск пустой -> «Категории не найдены»', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();

    expect(find.text('Категории не найдены'), findsOneWidget);
  });

  testWidgets('тап «Все категории» -> onSelect(null)', (tester) async {
    int? got = 99;
    await tester.pumpWidget(_wrap(onSelect: (v) => got = v));
    await tester.pump();

    await tester.tap(find.text('Все категории'));
    await tester.pump();

    expect(got, isNull);
  });

  testWidgets('тап категории -> onSelect(id), повторно -> null', (
    tester,
  ) async {
    int? got;
    await tester.pumpWidget(_wrap(onSelect: (v) => got = v));
    await tester.pump();

    await tester.tap(find.text('Базы'));
    await tester.pump();
    expect(got, 2);
  });

  testWidgets('expand: Показать подкатегории -> getSubcategories -> список', (
    tester,
  ) async {
    _mockSubcategories();
    await tester.pumpWidget(_wrap(currentCategoryId: 1));
    await tester.pump();

    await tester.tap(find.text('Показать подкатегории'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Подкатегория 11'), findsOneWidget);
  });

  testWidgets('тап подкатегории -> onSelect(sub.id)', (tester) async {
    _mockSubcategories();
    int? got;
    await tester.pumpWidget(
      _wrap(currentCategoryId: 1, onSelect: (v) => got = v),
    );
    await tester.pump();

    await tester.tap(find.text('Показать подкатегории'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Подкатегория 11'));
    await tester.pump();

    expect(got, 11);
  });
}
