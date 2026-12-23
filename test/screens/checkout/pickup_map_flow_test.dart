import 'dart:convert';

import 'package:beauty_rosha/screens/checkout/pickup_map_screen.dart';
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

Map<String, dynamic> _point(int id, String name) => {
  'id': '$id',
  'point_id': '$id',
  'name': name,
  'address': 'Адрес $id',
  'provider': 'yandex',
  'lat': 53.23,
  'lng': 34.32,
  'delivery_cost': 0,
  'original_cost': 0,
  'delivery_days': '1-3',
  'is_free': false,
};

Future<void> _pump(WidgetTester tester, FakeCity city) async {
  await tester.pumpWidget(pumpPickupMap(const PickupMapScreen(), city: city));
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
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

  testWidgets('1. _loadPoints успех -> точки в списке', (tester) async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/pickup/points')) {
          return _json({
            'success': true,
            'data': {
              'points': [_point(1, 'ПВЗ А')],
              'total': 1,
              'has_more': false,
            },
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await _pump(tester, FakeCity());
    // переключаем на список
    await tester.tap(find.text('Списком'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('ПВЗ А'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('2. _loadPoints 500 -> «Ошибка загрузки»', (tester) async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/pickup/points')) {
          return _json({}, 500);
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await _pump(tester, FakeCity());
    await tester.tap(find.text('Списком'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Ошибка загрузки'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('3. _loadPoints data не Map -> «Нет доступных пунктов»', (
    tester,
  ) async {
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/pickup/points')) {
          return _json({'success': true, 'data': 'not-map'});
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await _pump(tester, FakeCity());
    await tester.tap(find.text('Списком'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Нет доступных пунктов'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('4. _loadPoints поиск -> search в query', (tester) async {
    var searchSeen = false;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/pickup/points')) {
          if (req.url.queryParameters['search'] == 'пвз') {
            searchSeen = true;
          }
          return _json({
            'success': true,
            'data': {'points': <dynamic>[], 'total': 0, 'has_more': false},
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await _pump(tester, FakeCity());
    // поле поиска (в списке)
    await tester.tap(find.text('Списком'));
    await tester.pump(const Duration(milliseconds: 200));
    final searchField = find.byType(TextField);
    expect(searchField, findsOneWidget);
    await tester.enterText(searchField, 'ПВЗ');
    // дебаунс 400ms в onChanged (правило 113 — доигрываем таймер)
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 100));
    expect(searchSeen, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('5. _loadMore: has_more -> вторая страница (offset=20)', (
    tester,
  ) async {
    final offsets = <String>[];
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/pickup/points')) {
          offsets.add(req.url.queryParameters['offset'] ?? '0');
          final off =
              int.tryParse(req.url.queryParameters['offset'] ?? '0') ?? 0;
          // 20 точек в первой странице -> ListView реально скроллится
          final pts = <Map<String, dynamic>>[
            for (var i = 0; i < 20; i++)
              _point(off + i + 1, 'ПВЗ ${off + i + 1}'),
          ];
          return _json({
            'success': true,
            'data': {'points': pts, 'total': 40, 'has_more': off == 0},
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await _pump(tester, FakeCity());
    await tester.tap(find.text('Списком'));
    await tester.pump(const Duration(milliseconds: 200));
    // скролл вниз до конца — _loadMore (несколько drag'ов до maxScrollExtent)
    for (var i = 0; i < 5; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(offsets.contains('20'), isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('6. didChangeDependencies: смена города -> _loadPoints', (
    tester,
  ) async {
    var calls = 0;
    final city = FakeCity();
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/pickup/points')) {
          calls++;
          return _json({
            'success': true,
            'data': {'points': <dynamic>[], 'total': 0, 'has_more': false},
          });
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
    await _pump(tester, city);
    final before = calls;
    city.cityOverride = 'Москва';
    city.notifyListeners();
    await tester.pump(const Duration(milliseconds: 300));
    expect(calls, greaterThan(before));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('7. _preloadMapTiles: GPS fail -> /api/pickup/clusters', (
    tester,
  ) async {
    var clustersCalled = false;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/pickup/clusters')) {
          clustersCalled = true;
          return _json({
            'success': true,
            'data': {'clusters': <dynamic>[], 'singles': <dynamic>[]},
          });
        }
        return _json({
          'success': true,
          'data': {'points': <dynamic>[], 'total': 0, 'has_more': false},
        });
      }),
    );
    await _pump(tester, FakeCity());
    expect(clustersCalled, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
