import 'package:beauty_rosha/screens/update/update_required_screen.dart';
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
    await tester.pumpWidget(pumpUpdateRequired(const UpdateRequiredScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. есть кнопка обновления/позже', (tester) async {
    await tester.pumpWidget(pumpUpdateRequired(const UpdateRequiredScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    // есть хотя бы одна кнопка (Обновить/Позже)
    expect(
      find.byType(ElevatedButton).evaluate().length +
          find.byType(TextButton).evaluate().length,
      greaterThan(0),
    );
  });

  testWidgets('3. «Позже»/«Обновить» тексты', (tester) async {
    await tester.pumpWidget(pumpUpdateRequired(const UpdateRequiredScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    final hasUpdate = find.textContaining('Обновить').evaluate().isNotEmpty;
    final hasLater = find.textContaining('Позже').evaluate().isNotEmpty;
    expect(hasUpdate || hasLater, isTrue);
  });

  testWidgets('4. тап не крашит (url_launcher missing)', (tester) async {
    await tester.pumpWidget(pumpUpdateRequired(const UpdateRequiredScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    final later = find.textContaining('Позже');
    if (later.evaluate().isNotEmpty) {
      await tester.tap(later.first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. длинный pump -> нет exception', (tester) async {
    await tester.pumpWidget(pumpUpdateRequired(const UpdateRequiredScreen()));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
