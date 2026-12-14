import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/models/store.dart';
import 'package:beauty_rosha/screens/checkout/store_map_screen.dart';
import 'package:beauty_rosha/widgets/common/map_tile_layer.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

import '../../helpers/fake_http.dart';
import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _store(int id, String name) => {
  'id': id,
  'name': name,
  'address': 'Адрес $id',
  'lat': 53.23,
  'lng': 34.32,
};

http.Client _mock({
  List<Map<String, dynamic>> stores = const [],
  int status = 200,
  void Function(Uri)? onRequest,
}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    if (req.url.path == '/api/stores') {
      if (status != 200) return _json({}, status);
      return _json({'success': true, 'stores': stores});
    }
    if (req.url.path.contains('/api/stores/default')) {
      return _json({'success': true, 'data': <String, dynamic>{}});
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(pumpStoreMap(const StoreMapScreen()));
  for (var i = 0; i < 20; i++) {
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
    HttpOverrides.global = FakeHttpOverrides();
    MapTileLayer.setTilesEnabled(enabled: false);
    ApiService.resetCookiesLoading();
    await ApiService.clearSession();
  });
  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    ApiService.setClient(http.Client());
    HttpOverrides.global = null;
    MapTileLayer.resetTiles();
  });

  testWidgets('1. 200 -> карта/список (не крашится)', (tester) async {
    ApiService.setClient(_mock(stores: [_store(1, 'Магазин А')]));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. 500 -> getStores глотает -> пусто/не крашится', (
    tester,
  ) async {
    ApiService.setClient(_mock(status: 500));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('3. пусто -> не крашится', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. список магазинов -> не крашится', (tester) async {
    ApiService.setClient(_mock(stores: [_store(1, 'А'), _store(2, 'Б')]));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. сервис вызван', (tester) async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path == '/api/stores') calls++;
        return _json({'success': true, 'stores': <dynamic>[]});
      }),
    );
    await _pump(tester);
    expect(calls, greaterThanOrEqualTo(1));
  });
  testWidgets('6. «Списком» -> список, тап магазина -> popup (name/address)', (
    tester,
  ) async {
    ApiService.setClient(_mock(stores: [_store(1, 'Магазин А')]));
    await _pump(tester);
    // переключить на список
    await tester.tap(find.text('Списком'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Магазин А'), findsWidgets);
    // тап по магазину -> _selectedStore -> popup
    await tester.tap(find.text('Магазин А').first);
    await tester.pump(const Duration(milliseconds: 300));
    // popup: адрес магазина
    expect(find.text('Адрес 1'), findsWidgets);
  });

  testWidgets('7. 2 магазина в списке -> оба видны', (tester) async {
    ApiService.setClient(
      _mock(stores: [_store(1, 'Магазин А'), _store(2, 'Магазин Б')]),
    );
    await _pump(tester);
    await tester.tap(find.text('Списком'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Магазин А'), findsWidgets);
    expect(find.text('Магазин Б'), findsWidgets);
  });

  testWidgets('8. «На карте» после «Списком» -> карта (переключение)', (
    tester,
  ) async {
    ApiService.setClient(_mock(stores: [_store(1, 'Магазин А')]));
    await _pump(tester);
    await tester.tap(find.text('Списком'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('На карте'));
    await tester.pump(const Duration(milliseconds: 300));
    // не крашится, карта/список переключились
    expect(tester.takeException(), isNull);
  });

  testWidgets('9. selectedStore в конструкторе -> не крашится', (tester) async {
    ApiService.setClient(_mock(stores: [_store(1, 'Магазин А')]));
    await tester.pumpWidget(
      pumpStoreMap(
        StoreMapScreen(selectedStore: Store.fromJson(_store(1, 'Магазин А'))),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  });
}
