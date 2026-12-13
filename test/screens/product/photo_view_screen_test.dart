import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/product/photo_view_screen.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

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

  testWidgets('1. рендер одной картинки', (tester) async {
    await tester.pumpWidget(
      pumpPhotoView(
        const PhotoViewScreen(images: ['https://example.com/1.webp']),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. initialIndex', (tester) async {
    await tester.pumpWidget(
      pumpPhotoView(
        const PhotoViewScreen(
          images: ['https://example.com/1.webp', 'https://example.com/2.webp'],
          initialIndex: 1,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('3. пустой список -> не крашится', (tester) async {
    await tester.pumpWidget(pumpPhotoView(const PhotoViewScreen(images: [])));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. две картинки', (tester) async {
    await tester.pumpWidget(
      pumpPhotoView(
        const PhotoViewScreen(
          images: ['https://example.com/1.webp', 'https://example.com/2.webp'],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. длинный pump -> нет exception', (tester) async {
    await tester.pumpWidget(
      pumpPhotoView(
        const PhotoViewScreen(images: ['https://example.com/1.webp']),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
