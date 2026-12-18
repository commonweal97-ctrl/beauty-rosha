---
description: Гейты Flutter перед коммитом (format + analyze + test)
---
Прогони гейты в `~/Documents/beauty_rosha` и доложи реальный вывод:
1. `dart format --output=none --set-exit-if-changed lib test`
2. `flutter analyze`
3. `flutter test`

Ничего не правь. Если что-то красное — перечисли файлы/тесты и строки. Не пиши «должно работать» — только фактический результат.
