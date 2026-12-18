---
description: Аудит текущих изменений Flutter агентом guard (read-only)
agent: guard
subagent: true
---
Проверь текущие изменения во Flutter-репозитории Beauty Rosha:
- `git status --short`, `git diff`, при наличии — последний коммит.
- Сверь с контрактом `docs/ai-handoff/current/FLUTTER.md §2` и `~/Documents/broscha-work/PROJECT_MAP.md`.
- Проверь SSOT (цена с сервера, `CartProvider.itemsPayload`), гейты (format/analyze/test реально запускались и зелёные), список «не трогать».

Формат доклада: ВЕРДИКТ (PASS / FAIL / НЕ ПРОВЕРЕНО), риски с файлом и строкой, нарушения правил, чего не хватает для проверки.
Ничего не меняй.
