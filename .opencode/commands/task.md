---
description: Старт задачи по протоколу Flutter B-Роща (план → бэкап → правка → гейты → журнал)
---
Задача: $ARGUMENTS

Работай по протоколу `AGENTS.md` (репозиторий) и `~/Documents/broscha-work/AGENTS.md` (штаб):
1. Найди применимые правила: `grep -n` по `~/Documents/broscha-work/docs/ai-handoff/current/FLUTTER.md` (контракт §2) и `RULES.md`. Нет ответа — спроси.
2. План: файл(ы), что меняем, чем проверяем, как откатываем, риск.
3. Бэкап до правки: `~/Documents/broscha-work/scripts/backup-file.sh <file>`.
4. Правка: один патч — один файл.
5. Гейты: `dart format --output=none --set-exit-if-changed lib test` (0) → `flutter analyze` (0) → `flutter test` (зелёный).
6. Отчёт: файл → изменение → реальный вывод гейтов → коммит → как откатить. Запись в `~/Documents/broscha-work/journal/` обязательна.
7. Push, релиз, загрузка в сторы — только по явной команде.
