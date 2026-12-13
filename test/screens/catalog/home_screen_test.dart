import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/screens/catalog/home_screen.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

Product _product(int id, String name) => Product.fromJson({
  'id': id,
  'name': name,
  'slug': 'p$id',
  'price': 100,
  'stock': 10,
  'main_image': '',
  'gallery': <String>[],
  'attributes': <String, dynamic>{},
});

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
    await tester.pumpWidget(pumpHome(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. загрузка -> скелетон/«Подобрали для вас»', (tester) async {
    await tester.pumpWidget(
      pumpHome(const HomeScreen(), rec: FakeHomeRec(loading: true)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Подобрали'), findsWidgets);
  });

  testWidgets('3. товары -> ProductCard', (tester) async {
    await tester.pumpWidget(
      pumpHome(
        const HomeScreen(),
        rec: FakeHomeRec(items: [_product(1, 'Товар А')]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Товар А'), findsWidgets);
  });

  testWidgets('4. пусто -> не крашится', (tester) async {
    await tester.pumpWidget(pumpHome(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. два товара', (tester) async {
    await tester.pumpWidget(
      pumpHome(
        const HomeScreen(),
        rec: FakeHomeRec(items: [_product(1, 'А'), _product(2, 'Б')]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('А'), findsWidgets);
    expect(find.text('Б'), findsWidgets);
  });
}
