import 'package:beauty_rosha/core/date_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatDateLong', () {
    test('валидная дата → «5 дек 2026»', () {
      expect(formatDateLong('2026-12-05'), '5 дек 2026');
    });

    test('первый месяц → «1 янв 2026»', () {
      expect(formatDateLong('2026-01-01'), '1 янв 2026');
    });

    test('пусто → пусто', () {
      expect(formatDateLong(''), '');
    });

    test('невалидно → исходная строка', () {
      expect(formatDateLong('не дата'), 'не дата');
    });
  });

  group('formatDateShort', () {
    test('валидная дата → «5.12»', () {
      expect(formatDateShort('2026-12-05'), '5.12');
    });

    test('однозначный месяц → padLeft «5.01»', () {
      expect(formatDateShort('2026-01-05'), '5.01');
    });

    test('пусто → пусто', () {
      expect(formatDateShort(''), '');
    });

    test('невалидно → исходная строка', () {
      expect(formatDateShort('abc'), 'abc');
    });
  });

  group('formatDateDayMonth', () {
    test('2026-12-16 -> «16 дек»', () {
      expect(formatDateDayMonth('2026-12-16'), '16 дек');
    });

    test('2026-01-01 -> «1 янв» (день без нуля)', () {
      expect(formatDateDayMonth('2026-01-01'), '1 янв');
    });

    test('2026-05-09 -> «9 мая»', () {
      expect(formatDateDayMonth('2026-05-09'), '9 мая');
    });

    test('пусто -> пусто', () {
      expect(formatDateDayMonth(''), '');
    });

    test('невалидно -> исходная строка', () {
      expect(formatDateDayMonth('не дата'), 'не дата');
    });
  });
}
