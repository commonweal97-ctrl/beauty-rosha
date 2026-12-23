import 'dart:io';

import 'package:beauty_rosha/models/banner.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/banner_carousel.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_http.dart';
import '../helpers/pump_app.dart';

BannerItem _item(int id) => BannerItem(
  id: id,
  title: 'Banner $id',
  imageUrl: 'https://cdn.example.com/$id.webp',
  sortOrder: id,
);

void main() {
  HttpOverrides.global = FakeHttpOverrides();

  setUp(() {
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
  });

  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
  });
  testWidgets('empty banners -> no PageView', (tester) async {
    await tester.pumpWidget(pumpApp(const BannerCarousel(banners: [])));
    expect(find.byType(PageView), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('1 banner -> ImageLoader (no PageView)', (tester) async {
    await tester.pumpWidget(pumpApp(BannerCarousel(banners: [_item(1)])));
    await tester.pump();
    expect(find.byType(ImageLoader), findsOneWidget);
    expect(find.byType(PageView), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('2+ banners -> PageView', (tester) async {
    await tester.pumpWidget(
      pumpApp(BannerCarousel(banners: [_item(1), _item(2)])),
    );
    await tester.pump();
    expect(find.byType(PageView), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
