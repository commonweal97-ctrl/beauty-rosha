import 'package:beauty_rosha/screens/catalog/filter_screen.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/pump_app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
  });
  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
  });

  testWidgets('1. рендер -> не крашится', (tester) async {
    await tester.pumpWidget(pumpFilter(const FilterScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. есть текстовые поля/кнопки', (tester) async {
    await tester.pumpWidget(pumpFilter(const FilterScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(Text).evaluate().isNotEmpty, isTrue);
  });

  testWidgets('3. с предзаполненными фильтрами', (tester) async {
    await tester.pumpWidget(
      pumpFilter(
        const FilterScreen(priceFrom: 100, priceTo: 1000, stock: 'in_stock'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. minPrice/maxPrice', (tester) async {
    await tester.pumpWidget(pumpFilter(const FilterScreen(maxPrice: 9999)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. длинный pump -> нет exception', (tester) async {
    await tester.pumpWidget(pumpFilter(const FilterScreen()));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
