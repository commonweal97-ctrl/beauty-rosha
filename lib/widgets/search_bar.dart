// lib/widgets/search_bar.dart
//
// SearchBar — встроенная строка поиска (Ozon-уровень).
//
// Используется в CatalogScreen (заменяет AppBar-поиск) и на главной
// (app_header). Анимация: плавное расширение при фокусе (AnimatedContainer).
//
// Состояние — SearchProvider (единый для всех экранов).
// При фокусе — подсказки (SearchSuggestions), при Enter — результаты.

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Строка поиска с cancel-кнопкой (каталог, home).
class AppSearchBar extends StatefulWidget {
  /// Создаёт [AppSearchBar].
  const AppSearchBar({
    super.key,
    this.showCancel = false,
    this.onFocus,
    this.onCancel,
  });

  /// Если true — показывать «Отменить» (при активном поиске).
  final bool showCancel;

  /// Вызывается при фокусе (для CatalogScreen — переключение на поиск).
  final VoidCallback? onFocus;

  /// Вызывается при сбросе (для CatalogScreen — вернуться к каталогу).
  final VoidCallback? onCancel;

  @override
  State<AppSearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<AppSearchBar> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        widget.onFocus?.call();
        // Ozon-fix: при фокусе — вернуться к подсказкам (сбросить результаты).
        context.read<SearchProvider>().resetResults();
      }
    });
    // При изменении query (из провайдера) — синхронизировать поле.
    // (если провайдер очищен — очистить поле)
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProvider>();
    // Ozon-fix: синхронизация _controller с search.query.
    // Если провайдер обновил query (тап по подсказке) — обновить поле.
    // Если провайдер очищен — очистить поле.
    // Но: если поле в фокусе (пользователь печатает) — НЕ трогать.
    if (!_focusNode.hasFocus && _controller.text != search.query) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_controller.text != search.query) {
          _controller.text = search.query;
          _controller.selection = TextSelection.fromPosition(
            TextPosition(offset: _controller.text.length),
          );
        }
      });
    }

    return Row(
      children: [
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 48, maxHeight: 48),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(12),
              // Ozon-fix: тень (как WB — не вдавленность, а лёгкая тень)
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              onChanged: search.onSearchChanged,
              onSubmitted: (value) {
                FocusScope.of(context).unfocus(); // Ozon-fix: убрать клавиатуру
                search.performSearch(value);
              },
              style: TextStyle(color: context.colors.textPrimary, fontSize: 20),
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                hintText: 'Поиск по товарам...',
                hintStyle: TextStyle(
                  color: context.colors.textDisabled,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: context.colors.brand,
                  size: 26,
                ),
                suffixIcon: _controller.text.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _controller.clear();
                          search.onSearchChanged('');
                        },
                        child: Icon(
                          Icons.close,
                          color: context.colors.textMuted,
                          size: 20,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
        // Кнопка «Отменить» (при активном поиске).
        if (widget.showCancel)
          TextButton(
            onPressed: () {
              _focusNode.unfocus();
              widget.onCancel?.call(); // логика — в CatalogScreen
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: const Text(
              'Отменить',
              style: TextStyle(
                color: Colors.white, // Ozon-fix: белый (на красном)
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }
}
