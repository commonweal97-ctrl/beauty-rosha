// lib/screens/catalog/widgets/color_sheet.dart
//
// Нижний лист фильтра по цвету (catalog).
// Цвета — с сервера (FiltersService.colors), future передаётся снаружи.

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:flutter/material.dart';

/// Нижний лист фильтра по цвету.
class ColorSheet {
  /// Показывает лист фильтра по цвету.
  ///
  /// [future] — цвета с сервера (загружаются в экране).
  /// [selected] — текущий выбранный цвет (null — не выбран).
  /// [onSelect] — колбэк выбора (null — «Все цвета» / сброс).
  static Future<void> show(
    BuildContext context, {
    required Future<List<Map<String, dynamic>>> future,
    required String? selected,
    required void Function(String? color) onSelect,
  }) {
    final searchController = TextEditingController();
    // Ozon-fix: future/query/allColors — ВНЕ StatefulBuilder,
    // иначе setSheetState пересоздаёт builder и сбрасывает query.
    var allColors = <Map<String, dynamic>>[];
    var query = '';

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return FutureBuilder<List<Map<String, dynamic>>>(
            future: future,
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const _ColorSheetLoading();
              }
              allColors = snap.data ?? [];
              final filtered = query.isEmpty
                  ? allColors
                  : allColors
                        .where(
                          (c) => (c['name'] ?? '')
                              .toString()
                              .toLowerCase()
                              .contains(query.toLowerCase()),
                        )
                        .toList();

              return GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: ColoredBox(
                  color: Colors.transparent,
                  child: GestureDetector(
                    onTap: () {},
                    child: DraggableScrollableSheet(
                      initialChildSize: 0.7,
                      minChildSize: 0.4,
                      maxChildSize: 0.95,
                      builder: (ctx, scrollController) => Container(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(ctx).viewInsets.bottom,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                              child: Column(
                                children: [
                                  Center(
                                    child: Container(
                                      width: 40,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: context.colors.border,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Цвет',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: context.colors.surfaceAlt,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: TextField(
                                      controller: searchController,
                                      onChanged: (val) => setSheetState(() {
                                        query = val;
                                      }),
                                      decoration: InputDecoration(
                                        hintText: 'Поиск цвета...',
                                        hintStyle: TextStyle(
                                          color: context.colors.textDisabled,
                                          fontSize: 14,
                                        ),
                                        prefixIcon: Icon(
                                          Icons.search,
                                          color: context.colors.textDisabled,
                                          size: 20,
                                        ),
                                        border: InputBorder.none,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                              ),
                            ),
                            Expanded(
                              child: filtered.isEmpty
                                  ? Center(
                                      child: Text(
                                        'Цвета не найдены',
                                        style: TextStyle(
                                          color: context.colors.textMuted,
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      controller: scrollController,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      itemCount: filtered.length + 1,
                                      itemBuilder: (ctx, i) {
                                        if (i == 0) {
                                          // «Все цвета» (сброс)
                                          return _colorRow(
                                            ctx,
                                            null,
                                            'Все цвета',
                                            selected == null,
                                            () {
                                              Navigator.pop(ctx);
                                              onSelect(null);
                                            },
                                          );
                                        }
                                        final c = filtered[i - 1];
                                        final name = (c['name'] ?? '')
                                            .toString();
                                        final hex = (c['hex'] ?? '#ccc')
                                            .toString();
                                        final isSelected = selected == name;
                                        return _colorRow(
                                          ctx,
                                          hex,
                                          name,
                                          isSelected,
                                          () {
                                            Navigator.pop(ctx);
                                            onSelect(name);
                                          },
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    ).whenComplete(searchController.dispose);
  }

  static Widget _colorRow(
    BuildContext ctx,
    String? hex,
    String name,
    bool isSelected,
    VoidCallback onTap,
  ) {
    var color = Colors.transparent;
    if (hex != null) {
      try {
        var h = hex.replaceAll('#', '');
        if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
        color = Color(int.parse('FF$h', radix: 16));
      } on FormatException catch (_) {}
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? ctx.colors.brandLight : ctx.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? ctx.colors.brand : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            if (hex != null) ...[
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: ctx.colors.border),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? ctx.colors.brand
                      : ctx.colors.textSecondary,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check, size: 18, color: ctx.colors.brand),
          ],
        ),
      ),
    );
  }
}

class _ColorSheetLoading extends StatelessWidget {
  const _ColorSheetLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}
