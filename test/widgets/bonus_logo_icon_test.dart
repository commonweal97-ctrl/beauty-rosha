import 'package:beauty_rosha/widgets/bonus_logo_icon.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('default: size=20, CustomPaint rendered', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BonusLogoIcon()));
    expect(find.byType(BonusLogoIcon), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
    final sz = tester.widget<SizedBox>(
      find
          .descendant(
            of: find.byType(BonusLogoIcon),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(sz.width, 20);
    expect(sz.height, 20);
  });

  testWidgets('size: 32 -> SizedBox 32x32', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BonusLogoIcon(size: 32)));
    final sz = tester.widget<SizedBox>(
      find
          .descendant(
            of: find.byType(BonusLogoIcon),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(sz.width, 32);
    expect(sz.height, 32);
  });

  testWidgets('color: blue -> painter not null', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: BonusLogoIcon(color: Colors.blue)),
    );
    final cp = tester.widget<CustomPaint>(
      find
          .descendant(
            of: find.byType(BonusLogoIcon),
            matching: find.byType(CustomPaint),
          )
          .first,
    );
    expect(cp.painter, isNotNull);
  });

  testWidgets('rebuild same props -> no crash', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BonusLogoIcon()));
    await tester.pumpWidget(const MaterialApp(home: BonusLogoIcon()));
    expect(find.byType(BonusLogoIcon), findsOneWidget);
  });
}
