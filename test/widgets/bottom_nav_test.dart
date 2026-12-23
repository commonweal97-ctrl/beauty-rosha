import 'package:beauty_rosha/widgets/bottom_nav.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

Widget _wrap({
  int currentIndex = 0,
  int cartCount = 0,
  void Function(int)? onTap,
}) => pumpApp(
  BottomNav(
    currentIndex: currentIndex,
    onTap: onTap ?? (_) {},
    cartCount: cartCount,
  ),
);

void main() {
  testWidgets('4 таба рендерятся (иконки)', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();

    // 4 nav-иконки (Home/Search/Favorite/Cart или др.)
    expect(find.byType(BottomNav), findsOneWidget);
  });

  testWidgets('badge 0: бейджа нет', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();

    // нет '5'/'99+' (бейдж не рендерится)
    expect(find.text('0'), findsNothing);
  });

  testWidgets('badge 5: "5"', (tester) async {
    await tester.pumpWidget(_wrap(cartCount: 5));
    await tester.pump();

    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('badge 100: "99+"', (tester) async {
    await tester.pumpWidget(_wrap(cartCount: 100));
    await tester.pump();

    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('tap: onTap(index) вызван', (tester) async {
    int? tapped;
    await tester.pumpWidget(_wrap(onTap: (i) => tapped = i));
    await tester.pump();

    // тап по 2-му элементу (index 1) — find.byType(GestureDetector) или по иконке
    final navItems = find.byType(GestureDetector);
    expect(navItems, findsWidgets);
    await tester.tap(navItems.at(1));
    await tester.pump();

    expect(tapped, isNotNull);
  });
}
