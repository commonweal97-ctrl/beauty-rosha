# AGENTS.md — B-Роща / Flutter-клиент

> Читается автоматически в каждом чате этого репозитория.
> Серверная часть: `~/Documents/broscha-e2e/broscha-backend`. Контракт API — `docs/ai-handoff/current/FLUTTER.md §2` (на проде).
> Карта проекта и зеркало доков: `~/Documents/broscha-work/` (`PROJECT_MAP.md`).

## 0. Контекст

- Приложение **в проде** (App Store, Google Play, RuStore) — реальные покупатели и платежи.
- Flutter 3.47.8 stable. Backend — PHP 8.5 на Beget, API-контракт фиксирован.
- **Сервер — источник истины по деньгам.** Клиент ничего не досчитывает: цена, скидка, доставка, бонусы приходят готовыми.

## 1. СТОП-правила

1. **Никакой публикации без явной команды**: `release_all.sh` с загрузкой, отправка на review, изменение версии — только по прямому «делай релиз» / «выложи релиз приложения».
2. **`dart format` и `flutter analyze` — 0.** Ненулевой результат = не готово.
3. **Тесты до коммита:** `flutter test`. Известный красный: `checkout_button_test.dart` (loading) — не маскировать, чинить.
4. **Один шаг — одно сообщение**: правка ≠ тесты ≠ коммит ≠ релиз.
5. **Не менять контракт API в одиночку.** Если нужен новый/изменённый ответ сервера — сначала backend-коммит, потом клиент (`FLUTTER.md §2`).
6. **Не трогать** (см. §4) без отдельного обсуждения.
7. **`git push` — только по команде.**

## 2. SSOT (не дублировать логику)

- **Цена/скидка** — `price_display` с сервера (`fromJson`), никаких локальных `resolve`/`?? price * 0.95`.
- **Корзина** — `CartProvider.itemsPayload(ids)` — единственный источник payload для checkout/бонусов. Локальных `_buildItems`/`_cartItems` быть не должно.
- **`cart_count`** — Flutter считает локально (`_items.fold`); `cart_count` в ответах add/remove/update — для web JS; `/api/cart/count` — web-only.
- **Доставка** — `effectiveDeliveryCost` из ответа сервера, не пересчитывать на клиенте.
- **Бонусы** — `recalcWithBonus` (bonus_amount в initiate), `items` в initiate.

## 3. Гейты перед коммитом

```bash
dart format --output=none --set-exit-if-changed lib test   # 0
flutter analyze                                            # 0 issues
flutter test                                               # зелёный
```

## 3.1. Релиз приложения (по явной команде «выложи релиз»)

Порядок обязателен:
1. **Версия** — в `pubspec.yaml`, одна строка `version: X.Y.Z+N`: поднимаются **обе последние цифры +1** — patch (`Z+1`) и build (`N+1`). Пример: `1.1.78+6212 → 1.1.79+6213`. Android/iOS берут её из Flutter (`versionName/versionCode`, `FLUTTER_BUILD_NAME/NUMBER`), отдельно править не нужно. Версию обычно поднимает человек; если уже поднята — проверить `grep '^version:' pubspec.yaml`.
2. **Коммит + push**: закоммитить все правки Flutter (включая `pubspec.yaml`), проверить `git status --short` + `git diff --stat`, затем `git push origin main` (только по этой же команде на релиз).
3. **Запуск**: `~/release_all.sh` (скрипт на Mac). Он сам делает gate (`git pull --ff-only origin main` → `flutter pub get` → `flutter analyze lib/` 0 → `dart format --set-exit-if-changed lib test` 0 → `flutter test`), затем собирает APK/AAB/IPA, загружает APK на сайт (`https://бьютироща.рф/downloads/beauty-rosha.apk`), публикует в RuStore, Google Play (track `production`) и App Store Connect (TestFlight), архивирует артефакты в `~/releases/<timestamp>/`.
4. **Флаги** (если человек попросил иначе): `--no-upload-ios`, `--no-upload-android`, `--no-upload-googleplay`, `--no-upload`, `--skip-moderation`, `--gp-track=internal|beta|production`, `--submit-ios-review`.
5. **После**: сохранить путь к символам (`build/symbols/<timestamp>`, нужны для Crashlytics), доложить версию, статус каждого стора и APK-ссылку, записать в журнал штаба. Флагов `--skip-gate` нет.

## 4. Не трогать 🔒

- `assets/rive/cat.riv` (476 КБ, экспорт с ключами на Timeline) и `CatWidget`.
- `lib/widgets/common/cat_city_hint.dart` — двухшаговая подсказка, `prefsKey` public static, `_close` снимает overlay сразу.
- `lib/widgets/common/cat_bcard_hint.dart` — поздравление при активации Б-карты.
- `lib/screens/.../payment_webview_screen.dart` — polling каждые 3 сек с `remember_token` в `Cookie`, без `_safeCloseBrowser()` в `dispose`.
- `lib/widgets/.../cancel_payment_dialog.dart` — единый попап отмены.
- `ios/Flutter/Profile.xcconfig` — обязателен для TestFlight/Archive.
- `lib/.../mobile_menu.dart` — `_buildFeaturedBanner` (16:9), `_buildMediumBanner` (1:1, `title` обязателен).
- `lib/.../pickup_map_screen.dart` — два списка: `_allPoints` (карта, bbox) и `_listPoints` (список, пагинация). Не смешивать.

## 5. Подводные камни

- `modulateOpacity` во Flutter не сбрасывается — не использовать (Rive).
- iOS ATS для Яндекс Пэй: домены `yandex.ru`, `ya.ru`, `pay.ya.ru` и др. в `Info.plist` — не удалять.
- Яндекс Пэй: редирект — HTML `window.location.replace()`, не 302 (iOS WebView ломается).
- `first_order_app` скидка зависит от `User-Agent` (`BeautyRosha/... Dart`).
- После правки web-ассетов backend — `?v=N` в `scripts.php` (это backend, не здесь).

## 6. Отчёт

**файл → изменение → `dart format`/`analyze`/`test` → фактический вывод.** Без «должно работать».
