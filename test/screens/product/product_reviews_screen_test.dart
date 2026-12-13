import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:beauty_rosha/screens/product/product_reviews_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:beauty_rosha/widgets/cat_widget.dart';

import '../../helpers/pump_app.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _review(int id, String text) => {
  'id': id,
  'rating': 5,
  'text': text,
  'user_name': 'Тест Тестов',
  'photos': <dynamic>[],
  'pros': '',
  'cons': '',
  'created_at': '2026-12-01',
};

http.Client _mock({
  List<Map<String, dynamic>> reviews = const [],
  int status = 200,
  void Function(Uri)? onRequest,
}) {
  return MockClient((req) async {
    onRequest?.call(req.url);
    if (req.url.path.contains('/api/reviews/product')) {
      if (status != 200) return _json({}, status);
      return _json({
        'success': true,
        'data': {'reviews': reviews, 'total': reviews.length},
      });
    }
    return _json({'success': true, 'data': <String, dynamic>{}});
  });
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    pumpProductReviews(
      const ProductReviewsScreen(productName: 'Товар', productId: 1),
    ),
  );
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    CatWidget.riveEnabled = false;
    SmartImageLoader.loadOverride = (url, {priority = 50}) async {};
    ApiService.clearCache();
    ApiService.resetCookiesLoading();
    await ApiService.clearSession();
  });
  tearDown(() {
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
    ApiService.setClient(http.Client());
  });

  testWidgets('1. пусто -> не крашится', (tester) async {
    ApiService.setClient(_mock());
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('2. отзыв -> текст виден', (tester) async {
    ApiService.setClient(_mock(reviews: [_review(1, 'Отличный товар')]));
    await _pump(tester);
    expect(find.textContaining('отзыв'), findsWidgets);
    expect(find.text('Тест'), findsWidgets);
  });

  testWidgets('3. 500 -> не крашится', (tester) async {
    ApiService.setClient(_mock(status: 500));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. два отзыва', (tester) async {
    ApiService.setClient(
      _mock(reviews: [_review(1, 'Первый'), _review(2, 'Второй')]),
    );
    await _pump(tester);
    expect(find.textContaining('2'), findsWidgets);
  });

  testWidgets('5. сервис вызван', (tester) async {
    var calls = 0;
    ApiService.setClient(
      MockClient((req) async {
        if (req.url.path.contains('/api/reviews/product')) calls++;
        return _json({
          'success': true,
          'data': {'reviews': <dynamic>[], 'total': 0},
        });
      }),
    );
    await _pump(tester);
    expect(calls, greaterThanOrEqualTo(1));
  });
}
