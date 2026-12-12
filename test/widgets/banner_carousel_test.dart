import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

import 'package:beauty_rosha/models/banner.dart';
import 'package:beauty_rosha/widgets/banner_carousel.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';

// 1x1 transparent PNG
final Uint8List _tinyPng = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

class _FakeHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _FakeHttpClient();
  }
}

class _FakeHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpClientRequest();
  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakeHttpClientRequest implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();
  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakeHttpClientResponse implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _tinyPng.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_tinyPng]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

BannerItem _item(int id) => BannerItem(
  id: id,
  title: 'Banner $id',
  imageUrl: 'https://cdn.example.com/$id.webp',
  sortOrder: id,
);

void main() {
  HttpOverrides.global = _FakeHttpOverrides();

  setUp(() {
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
  });

  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
  });
  testWidgets('empty banners -> no PageView', (tester) async {
    await tester.pumpWidget(
      pumpApp(const BannerCarousel(banners: [])),
    );
    expect(find.byType(PageView), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('1 banner -> ImageLoader (no PageView)', (tester) async {
    await tester.pumpWidget(
      pumpApp(BannerCarousel(banners: [_item(1)])),
    );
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
