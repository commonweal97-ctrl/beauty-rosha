// lib/screens/profile/purchases_filter_sheets.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Шит выбора сортировки покупок.
void showPurchasesSortSheet({
  required BuildContext context,
  required List<Map<String, String>> sortOptions,
  required String selectedSort,
  required ValueChanged<String> onSelected,
}) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
          const SizedBox(height: 20),
          const Text(
            'Сортировка',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          ...sortOptions.map(
            (s) => GestureDetector(
              onTap: () {
                Navigator.pop(ctx);
                onSelected(s['key']!);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: selectedSort == s['key']
                      ? context.colors.brandLight
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Text(
                      s['label']!,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: selectedSort == s['key']
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: selectedSort == s['key']
                            ? context.colors.brand
                            : context.colors.textPrimary,
                      ),
                    ),
                    if (selectedSort == s['key']) const Spacer(),
                    if (selectedSort == s['key'])
                      Icon(Icons.check, color: context.colors.brand, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Шит выбора наличия покупок.
void showPurchasesStockSheet({
  required BuildContext context,
  required String selectedStock,
  required ValueChanged<String> onSelected,
}) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
          const SizedBox(height: 20),
          const Text(
            'Наличие',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          ...['all', 'inselectedStock', 'out_ofselectedStock'].map((key) {
            String label;
            switch (key) {
              case 'inselectedStock':
                label = 'В наличии';
              case 'out_ofselectedStock':
                label = 'Не в наличии';
              default:
                label = 'Все';
            }
            return GestureDetector(
              onTap: () {
                Navigator.pop(ctx);
                onSelected(key);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: selectedStock == key
                      ? context.colors.brandLight
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: selectedStock == key
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: selectedStock == key
                            ? context.colors.brand
                            : context.colors.textPrimary,
                      ),
                    ),
                    if (selectedStock == key) const Spacer(),
                    if (selectedStock == key)
                      Icon(Icons.check, color: context.colors.brand, size: 20),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    ),
  );
}

/// Шит выбора бренда покупок.
void showPurchasesBrandSheet({
  required BuildContext context,
  required List<Map<String, dynamic>> brands,
  required String? selectedBrand,
  required ValueChanged<String?> onSelected,
}) {
  final brandSearch = TextEditingController();
  var filteredBrands = List<Map<String, dynamic>>.from(brands);

  unawaited(
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        behavior: HitTestBehavior.opaque,
        child: DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (ctx, scrollController) => StatefulBuilder(
            builder: (ctx, setSheetState) => GestureDetector(
              onTap: () {},
              child: Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                ),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 12),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.colors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Бренд',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: brandSearch,
                        onChanged: (val) => setSheetState(() {
                          filteredBrands = val.isEmpty
                              ? List.from(brands)
                              : brands
                                    .where(
                                      (b) => (b['name'] as String)
                                          .toLowerCase()
                                          .contains(val.toLowerCase()),
                                    )
                                    .toList();
                        }),
                        decoration: InputDecoration(
                          hintText: 'Поиск бренда...',
                          prefixIcon: Icon(
                            Icons.search,
                            color: context.colors.textMuted,
                            size: 20,
                          ),
                          filled: true,
                          fillColor: context.colors.surfaceAlt,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          _buildBrandTile(
                            context,
                            'Все бренды',
                            null,
                            selectedBrand == null,
                            () {
                              Navigator.pop(ctx);
                              onSelected(null);
                            },
                          ),
                          ...filteredBrands.map((b) {
                            final name = b['name'] as String;
                            final logo = b['logo'] as String?;
                            return _buildBrandTile(
                              context,
                              name,
                              logo,
                              selectedBrand == name,
                              () {
                                Navigator.pop(ctx);
                                onSelected(name);
                              },
                            );
                          }),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _buildBrandTile(
  BuildContext context,
  String name,
  String? logoUrl,
  bool isSelected,
  VoidCallback onTap,
) {
  final initials = name == 'Все бренды'
      ? '⊕'
      : name.isNotEmpty
      ? name.substring(0, 2).toUpperCase()
      : '?';
  return GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected ? context.colors.brandLight : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isSelected
                  ? context.colors.brand.withValues(alpha: 0.1)
                  : context.colors.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: logoUrl != null && logoUrl.isNotEmpty
                ? ImageLoader(
                    imageUrl: logoUrl,
                    width: 36,
                    height: 36,
                    borderRadius: 8,
                    errorIcon: Icons.business,
                    errorIconSize: 14,
                  )
                : Center(
                    child: Text(
                      initials,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? context.colors.brand
                            : context.colors.textMuted,
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 15,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? context.colors.brand
                    : context.colors.textPrimary,
              ),
            ),
          ),
          if (isSelected)
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: context.colors.brand,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 14),
            ),
        ],
      ),
    ),
  );
}
