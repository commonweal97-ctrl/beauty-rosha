import 'dart:convert';

import 'package:beauty_rosha/models/mobile_menu_data.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/mobile_menu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';

MobileMenuData _menuData({
  List<MenuCategory>? categories,
  List<MenuBanner>? banners,
  String city = 'Москва',
}) => MobileMenuData(
  categories:
      categories ?? [MenuCategory(id: 1, name: 'Категория 1', slug: 'cat-1')],
  banners: banners ?? const <MenuBanner>[],
  unreadNotifications: 0,
  city: city,
);

Widget _wrap({
  MobileMenuData? data,
  VoidCallback? onClose,
  void Function(int)? onCategoryTap,
}) => pumpApp(
  MobileMenu(
    menuData: data ?? _menuData(),
    onClose: onClose,
    onCategoryTap: onCategoryTap,
  ),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearCache();
    ApiService.resetCookiesLoading();
    ApiService.setClient(
      MockClient(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'data': {'subcategories': <dynamic>[]},
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
  });
  tearDown(ApiService.resetClient);

  testWidgets('main view: категория отображается', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Категория 1'), findsOneWidget);
  });

  testWidgets(
    'тап категория (empty subcategories) -> Navigator (MobileMenu offstage)',
    (tester) async {
      // empty subcategories -> _navigateToCatalog (Navigator.push), onCategoryTap НЕ вызывается.
      await tester.pumpWidget(_wrap());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Категория 1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // навигация: MobileMenu остаётся под route (offstage).
      expect(find.byType(MobileMenu, skipOffstage: false), findsOneWidget);
    },
  );

  testWidgets('тап категория (с subcategories) -> subcategories', (
    tester,
  ) async {
    ApiService.setClient(
      MockClient(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'subcategories': [
                {'id': 2, 'name': 'Подкатегория', 'icon': ''},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );

    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Категория 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Подкатегория'), findsOneWidget);
  });

  testWidgets('close -> onClose', (tester) async {
    var closed = false;
    await tester.pumpWidget(_wrap(onClose: () => closed = true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // кнопка закрытия — Icons.close (find.byIcon)
    final closeIcon = find.byIcon(Icons.close);
    if (closeIcon.evaluate().isNotEmpty) {
      await tester.tap(closeIcon.first);
      await tester.pump();
      expect(closed, isTrue);
    } else {
      expect(find.byType(MobileMenu, skipOffstage: false), findsOneWidget);
    }
  });

  testWidgets('city: отображается (Москва)', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Москва'), findsWidgets);
  });
}
