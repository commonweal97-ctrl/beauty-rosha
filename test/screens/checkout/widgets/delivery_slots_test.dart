import 'package:beauty_rosha/screens/checkout/widgets/delivery_slots.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

void _mockSlots(List<Map<String, dynamic>> dates) {
  ApiService.setClient(
    MockClient((req) async {
      if (req.url.path == '/api/delivery/courier-slots') {
        return http.Response(
          '{"success":true,"data":{"dates":${_encode(dates)}}}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{"success":true,"data":{}}', 200);
    }),
  );
}

String _encode(List<Map<String, dynamic>> dates) {
  // простой JSON: dates уже строки (значения) — собираем вручную
  final items = dates
      .map((d) {
        final slots = (d['slots'] as List).map((s) => '"$s"').join(',');
        return '{"value":"${d['value']}","chip_label":"${d['chip_label']}","full_label":"${d['full_label']}","slots":[$slots]}';
      })
      .join(',');
  return '[$items]';
}

Widget _wrap({void Function(String, String)? onSelect}) => pumpApp(
  Scaffold(
    body: SizedBox(
      width: 600,
      child: DeliverySlots(onSlotSelected: onSelect ?? (_, _) {}),
    ),
  ),
);

void main() {
  setUp(ApiService.clearCache);

  testWidgets('слоты -> рендер даты/времени, выбор по умолчанию', (
    tester,
  ) async {
    _mockSlots([
      {
        'value': '2025-12-15',
        'chip_label': '15 дек',
        'full_label': '15 декабря',
        'slots': ['10:00-12:00', '12:00-14:00'],
      },
    ]);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(find.text('15 дек'), findsOneWidget);
    expect(find.textContaining('Доставим 15 декабря'), findsOneWidget);
    expect(find.text('10:00 до 12:00'), findsOneWidget);
    expect(find.text('12:00 до 14:00'), findsOneWidget);
  });

  testWidgets('пустые слоты -> «Доставка недоступна...»', (tester) async {
    _mockSlots([]);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    expect(find.text('Доставка недоступна в ближайшие 7 дней'), findsOneWidget);
  });

  testWidgets('выбор времени -> onSlotSelected(date, time)', (tester) async {
    final calls = <List<String>>[];
    _mockSlots([
      {
        'value': '2025-12-15',
        'chip_label': '15 дек',
        'full_label': '15 декабря',
        'slots': ['10:00-12:00', '12:00-14:00'],
      },
    ]);
    await tester.pumpWidget(_wrap(onSelect: (d, t) => calls.add([d, t])));
    await tester.pumpAndSettle();

    // по умолчанию выбран первый слот (onSlotSelected вызван при загрузке)
    expect(calls, isNotEmpty);

    await tester.tap(find.text('12:00 до 14:00'));
    await tester.pump();
    expect(calls.last, ['2025-12-15', '12:00-14:00']);
  });

  testWidgets('дата без слотов -> «На выбранную дату нет...»', (tester) async {
    _mockSlots([
      {
        'value': '2025-12-15',
        'chip_label': '15 дек',
        'full_label': '15 декабря',
        'slots': ['10:00-12:00'],
      },
      {
        'value': '2025-12-16',
        'chip_label': '16 дек',
        'full_label': '16 декабря',
        'slots': <String>[],
      },
    ]);
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    // переключаемся на 16 дек (без слотов)
    await tester.tap(find.text('16 дек'));
    await tester.pumpAndSettle();
    expect(
      find.text('На выбранную дату нет доступных интервалов'),
      findsOneWidget,
    );
  });

  testWidgets('выбор другой даты -> onSlotSelected с новым временем', (
    tester,
  ) async {
    final calls = <List<String>>[];
    _mockSlots([
      {
        'value': '2025-12-15',
        'chip_label': '15 дек',
        'full_label': '15 декабря',
        'slots': ['10:00-12:00'],
      },
      {
        'value': '2025-12-16',
        'chip_label': '16 дек',
        'full_label': '16 декабря',
        'slots': ['14:00-16:00'],
      },
    ]);
    await tester.pumpWidget(_wrap(onSelect: (d, t) => calls.add([d, t])));
    await tester.pumpAndSettle();

    await tester.tap(find.text('16 дек'));
    await tester.pumpAndSettle();
    expect(calls.last, ['2025-12-16', '14:00-16:00']);
  });
}
