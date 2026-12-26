import 'dart:io';

import 'package:beauty_rosha/models/app_popup_banner.dart';
import 'package:beauty_rosha/widgets/app_popup_banner_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_http.dart';
import '../helpers/pump_app.dart';

AppPopupBanner _banner({
  int id = 1,
  String title = 'Заголовок',
  String? subtitle = 'Подзаголовок',
  String imageUrl = '',
  String? linkUrl,
  String? ctaText,
}) => AppPopupBanner(
  id: id,
  title: title,
  subtitle: subtitle,
  imageUrl: imageUrl,
  linkUrl: linkUrl,
  ctaText: ctaText,
  sortOrder: 0,
);

Widget _wrap(AppPopupBanner banner) =>
    pumpApp(SizedBox(height: 800, child: AppPopupBannerSheet(banner: banner)));

void main() {
  HttpOverrides.global = FakeHttpOverrides();

  testWidgets('рендер: title + subtitle + CTA (fallback Подробнее)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(_banner()));
    await tester.pump();

    expect(find.text('Заголовок'), findsOneWidget);
    expect(find.text('Подзаголовок'), findsOneWidget);
    expect(find.text('Подробнее'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });

  testWidgets('ctaText задан -> используется он', (tester) async {
    await tester.pumpWidget(_wrap(_banner(ctaText: 'Потратить')));
    await tester.pump();

    expect(find.text('Потратить'), findsOneWidget);
    expect(find.text('Подробнее'), findsNothing);
  });

  testWidgets('пустой title/subtitle -> не рендерятся', (tester) async {
    await tester.pumpWidget(_wrap(_banner(title: '', subtitle: null)));
    await tester.pump();

    expect(find.text('Заголовок'), findsNothing);
    expect(find.text('Подзаголовок'), findsNothing);
    // CTA остаётся
    expect(find.text('Подробнее'), findsOneWidget);
  });

  testWidgets('imageUrl пустой -> нет Image.network', (tester) async {
    await tester.pumpWidget(_wrap(_banner()));
    await tester.pump();

    expect(find.byType(Image), findsNothing);
  });

  testWidgets('imageUrl задан -> Image.network есть', (tester) async {
    await tester.pumpWidget(
      _wrap(_banner(imageUrl: 'https://example.com/banner.jpg')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('CTA тап: Navigator.pop (шит закрывается)', (tester) async {
    var popped = false;
    await tester.pumpWidget(
      pumpApp(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              await showModalBottomSheet<void>(
                context: context,
                builder: (_) =>
                    AppPopupBannerSheet(banner: _banner(linkUrl: '')),
              );
              popped = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Подробнее'));
    await tester.pumpAndSettle();

    expect(popped, isTrue);
  });

  testWidgets('CTA тап с linkUrl не падает (DeepLinkHandler)', (tester) async {
    await tester.pumpWidget(
      pumpApp(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) =>
                  AppPopupBannerSheet(banner: _banner(linkUrl: '/catalog')),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Подробнее'));
    await tester.pumpAndSettle();

    // шит закрыт, ошибок нет
    expect(find.text('Подробнее'), findsNothing);
  });
}
