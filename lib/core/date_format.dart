// lib/core/date_format.dart
//
// Pure-форматирование дат (1:1 из order_detail_screen, вынесено для тестов).

/// Длинный формат: «5 дек 2026». Пусто/невалидно → исходная строка.
String formatDateLong(String dateStr) {
  if (dateStr.isEmpty) return '';
  try {
    final date = DateTime.parse(dateStr);
    const months = [
      'янв',
      'фев',
      'мар',
      'апр',
      'мая',
      'июн',
      'июл',
      'авг',
      'сен',
      'окт',
      'ноя',
      'дек',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  } on Object catch (_) {
    return dateStr;
  }
}

/// Короткий формат: «05.12». Пусто/невалидно → исходная строка.
String formatDateShort(String dateStr) {
  if (dateStr.isEmpty) return '';
  try {
    final date = DateTime.parse(dateStr);
    return '${date.day}.${date.month.toString().padLeft(2, '0')}';
  } on Object catch (_) {
    return dateStr;
  }
}

/// День + краткий месяц: «1 янв». Пусто/невалидно → исходная строка.
String formatDateDayMonth(String dateStr) {
  if (dateStr.isEmpty) return '';
  try {
    final date = DateTime.parse(dateStr);
    const months = [
      'янв',
      'фев',
      'мар',
      'апр',
      'мая',
      'июн',
      'июл',
      'авг',
      'сен',
      'окт',
      'ноя',
      'дек',
    ];
    return '${date.day} ${months[date.month - 1]}';
  } on Object catch (_) {
    return dateStr;
  }
}
