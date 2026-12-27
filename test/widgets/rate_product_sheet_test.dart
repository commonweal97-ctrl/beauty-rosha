import 'dart:convert';
import 'dart:io';

import 'package:beauty_rosha/core/navigation.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/rate_product_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_http.dart';
import '../helpers/pump_app.dart';

http.Response _json(Object body, [int code = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  code,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

class _ApiMock {
  Map<String, dynamic> bonuses = {
    'success': true,
    'data': {
      'max_bonus': 100,
      'comment_bonus': 20,
      'photo_bonus': 40,
      'video_bonus': 40,
    },
  };
  Map<String, dynamic> save = {
    'success': true,
    'message': 'Спасибо!',
    'data': {'bonus_earned': 0},
  };
  int bonusesCode = 200;
  int saveCode = 200;
  final List<String> calls = [];

  void install() {
    ApiService.setClient(
      MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        if (req.url.path == '/api/products/bonuses') {
          return _json(bonuses, bonusesCode);
        }
        if (req.url.path == '/api/reviews/save') {
          return _json(save, saveCode);
        }
        return _json({'success': true, 'data': <String, dynamic>{}});
      }),
    );
  }
}

Map<String, dynamic> _item({
  int id = 1,
  String name = 'Крем для рук',
  String brand = 'Murena',
  String? mainImage,
  bool isEdit = false,
  int? existingRating,
  String? existingPros,
  String? existingCons,
  String? existingText,
  String? orderDate,
  int commentBonus = 0,
  int photoBonus = 0,
  int videoBonus = 0,
  int? reviewId,
}) => {
  'id': id,
  'name': name,
  'brand': brand,
  'main_image': mainImage,
  'is_edit': isEdit,
  'existing_rating': existingRating,
  'existing_pros': existingPros,
  'existing_cons': existingCons,
  'existing_text': existingText,
  'order_date': orderDate,
  'comment_bonus': commentBonus,
  'photo_bonus': photoBonus,
  'video_bonus': videoBonus,
  'review_id': reviewId,
};

Future<void> _openSheet(
  WidgetTester tester,
  Map<String, dynamic> item, {
  VoidCallback? onRated,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: appNavigatorKey,
      theme: testTheme(),
      home: Scaffold(
        body: Builder(
          builder: (ctx) => Center(
            child: ElevatedButton(
              onPressed: () =>
                  RateProductSheet.show(ctx, item, onRated ?? () {}),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ApiService.clearCache();
    HttpOverrides.global = FakeHttpOverrides();
  });

  tearDown(() {
    ApiService.clearCache();
    HttpOverrides.global = null;
  });

  testWidgets('show: открывает bottom-sheet с оценкой', (tester) async {
    _ApiMock().install();
    await _openSheet(tester, _item());

    expect(find.byType(RateProductSheet), findsOneWidget);
    expect(find.text('Ваша оценка'), findsOneWidget);
    expect(find.text('Всё здорово'), findsOneWidget);
  });

  testWidgets('рендер: бренд, имя, поля, кнопка', (tester) async {
    _ApiMock().install();
    await _openSheet(tester, _item());

    expect(find.text('Murena'), findsOneWidget);
    expect(find.text('Крем для рук'), findsOneWidget);
    expect(find.text('Что понравилось'), findsWidgets);
    // Секции ниже сгиба — скроллим ListView до кнопки отправки.
    await tester.scrollUntilVisible(
      find.text('Отправить на проверку'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Отправить на проверку'), findsOneWidget);
  });

  testWidgets('бонусы: загрузка с API -> бейдж', (tester) async {
    final api = _ApiMock();
    api.install();
    await _openSheet(tester, _item());

    expect(api.calls, contains('GET /api/products/bonuses'));
    await tester.scrollUntilVisible(
      find.text('+20 бонусов'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('+20 бонусов'), findsWidgets);
  });

  testWidgets('бонусы: ошибка API -> без бейджа', (tester) async {
    final api = _ApiMock()
      ..bonusesCode = 500
      ..bonuses = {'success': false, 'message': 'boom'};
    api.install();
    await _openSheet(tester, _item());

    expect(api.calls, contains('GET /api/products/bonuses'));
    expect(find.textContaining('+20 бонусов'), findsNothing);
  });

  testWidgets('edit: заголовок, поля, кнопка', (tester) async {
    _ApiMock().install();
    await _openSheet(
      tester,
      _item(
        isEdit: true,
        existingRating: 3,
        existingPros: 'Удобно',
        existingCons: 'Дорого',
        existingText: 'Норм',
        reviewId: 7,
      ),
    );

    expect(find.text('Редактирование отзыва'), findsOneWidget);
    expect(find.text('Измените ваш отзыв'), findsOneWidget);
    expect(find.text('Удобно'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Дорого'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Дорого'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Норм'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Норм'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Сохранить изменения'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Сохранить изменения'), findsOneWidget);
  });

  testWidgets('счётчик: осталось 40 символов -> бонус активирован', (
    tester,
  ) async {
    _ApiMock().install();
    await _openSheet(tester, _item());

    expect(find.textContaining('Осталось 40 символов'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'a' * 40);
    await tester.pump();
    expect(find.textContaining('Бонус активирован!'), findsOneWidget);
  });

  testWidgets('дата получения: order_date -> Получен', (tester) async {
    _ApiMock().install();
    await _openSheet(tester, _item(orderDate: '2026-12-27 10:00:00'));
    expect(find.text('Получен: 2026-12-27'), findsOneWidget);
  });

  testWidgets('дата получения: пусто -> Офлайн-покупка', (tester) async {
    _ApiMock().install();
    await _openSheet(tester, _item());
    expect(find.text('Получен: Офлайн-покупка'), findsOneWidget);
  });

  testWidgets('рейтинг: тап по 1-й звезде -> Всё очень плохо', (tester) async {
    _ApiMock().install();
    await _openSheet(tester, _item());

    await tester.tap(find.byIcon(Icons.star).first);
    await tester.pump();
    expect(find.text('Всё очень плохо'), findsOneWidget);
  });

  testWidgets('submit: успех без бонусов', (tester) async {
    final api = _ApiMock();
    api.install();
    var rated = false;
    await _openSheet(tester, _item(), onRated: () => rated = true);

    await tester.scrollUntilVisible(
      find.text('Отправить на проверку'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Отправить на проверку'));
    await tester.pumpAndSettle();

    expect(api.calls, contains('POST /api/reviews/save'));
    expect(rated, isTrue);
    expect(find.textContaining('Спасибо за отзыв'), findsOneWidget);
  });

  testWidgets('submit: успех с бонусами', (tester) async {
    final api = _ApiMock()
      ..save = {
        'success': true,
        'message': 'Спасибо!',
        'data': {'bonus_earned': 50},
      };
    api.install();
    await _openSheet(tester, _item());

    await tester.scrollUntilVisible(
      find.text('Отправить на проверку'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Отправить на проверку'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Начислено: 50 бонусов'), findsOneWidget);
  });

  testWidgets('submit: ошибка API -> snackbar', (tester) async {
    final api = _ApiMock()
      ..saveCode = 500
      ..save = {'success': false, 'message': 'Ошибка сервера'};
    api.install();
    await _openSheet(tester, _item());

    await tester.scrollUntilVisible(
      find.text('Отправить на проверку'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Отправить на проверку'));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
  });
}
