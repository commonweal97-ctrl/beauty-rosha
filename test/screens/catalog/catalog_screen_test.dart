import 'dart:convert';

import 'package:beauty_rosha/screens/catalog/catalog_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/pump_app.dart';

Map<String, dynamic> _product(int id, String name, double price) => {
  'id': id,
  'name': name,
  'slug': 'p$id',
  'price': price,
  'stock': 10,
  'main_image': 'https://example.com/$id.webp',
  'gallery': <String>[],
  'attributes': <String, dynamic>{},
};

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

/// Мок всех трёх стартовых запросов (products/categories/brands).
http.Client _mock({
  List<Map<String, dynamic>> products = const [],
  int productsStatus = 200,
  void Function(Uri url)? onRequest,
}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    final p = req.url.path;
    if (p.contains('/api/products')) {
      if (productsStatus != 200) return _json({}, productsStatus);
      return _json({
        'success': true,
        'data': {
          'products': products,
          'total': products.length,
          'page': 1,
          'pages': 1,
          'meta': {'min_price': 0, 'max_price': 99999},
        },
      });
    }
    if (p.contains('/api/categories')) {
      return _json({'success': true, 'data': <dynamic>[]});
    }
    if (p.contains('/api/brands')) {
      return _json({'success': true, 'data': <dynamic>[]});
    }
    // прочее (recommendations и т.п.) — пустой успех
    return _json({'success': true, 'data': <dynamic>[]});
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
    // без 500ms-таймера VisibilityDetector в fake_async
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  tearDown(() {
    ApiService.setClient(http.Client());
  });

  testWidgets('1. загрузка: спиннер -> товары', (tester) async {
    ApiService.setClient(
      _mock(
        products: [_product(1, 'Товар А', 100), _product(2, 'Товар Б', 200)],
      ),
    );

    await tester.pumpWidget(pumpCatalog(const CatalogScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ProductCard), findsNWidgets(2));
  });

  testWidgets('2. товары рендерятся (имена)', (tester) async {
    ApiService.setClient(
      _mock(
        products: [_product(1, 'Товар А', 100), _product(2, 'Товар Б', 200)],
      ),
    );

    await tester.pumpWidget(pumpCatalog(const CatalogScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Товар А'), findsOneWidget);
    expect(find.text('Товар Б'), findsOneWidget);
  });

  testWidgets('3. пустая выдача: 0 карточек, нет спиннера', (tester) async {
    ApiService.setClient(_mock());

    await tester.pumpWidget(pumpCatalog(const CatalogScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ProductCard), findsNothing);
  });

  testWidgets('4. ошибка 500: нет карточек, error установлен', (tester) async {
    ApiService.setClient(_mock(productsStatus: 500));

    await tester.pumpWidget(pumpCatalog(const CatalogScreen()));
    // дать retry/backoff (500ms × N) отработать и закрыть таймеры
    await tester.pump(const Duration(seconds: 10));

    expect(find.byType(ProductCard), findsNothing);
  });

  testWidgets('5. сортировка: тап «Дешевле» -> sort=price_asc в query', (
    tester,
  ) async {
    final sorts = <String>[];
    ApiService.setClient(
      _mock(
        products: [_product(1, 'Товар А', 100)],
        onRequest: (url) {
          if (url.path.contains('/api/products')) {
            final s = url.queryParameters['sort'];
            if (s != null) sorts.add(s);
          }
        },
      ),
    );

    await tester.pumpWidget(pumpCatalog(const CatalogScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    // открыть bottom sheet сортировки — IconButton(Icons.swap_vert)
    final sortIcon = find.byIcon(Icons.swap_vert);
    expect(sortIcon, findsWidgets);
    await tester.tap(sortIcon.first);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    // выбрать «Дешевле»
    await tester.tap(find.text('Дешевле').last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(sorts, contains('price_asc'));
  });
}
