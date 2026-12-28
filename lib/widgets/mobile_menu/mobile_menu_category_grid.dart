import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/mobile_menu_data.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Сетка категорий мобильного меню (по 3 в ряд).
class MobileMenuCategoryGrid extends StatelessWidget {
  /// Создаёт сетку категорий.
  const MobileMenuCategoryGrid({
    required this.categories,
    required this.itemSize,
    required this.onTap,
    super.key,
  });

  /// Категории текущего уровня.
  final List<MenuCategory> categories;

  /// Размер одной плитки категории.
  final double itemSize;

  /// Тап по категории.
  final void Function(MenuCategory category) onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _chunkCategories(categories, 3)
          .map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                children: [
                  for (var i = 0; i < row.length; i++) ...[
                    if (i > 0) const SizedBox(width: 2),
                    SizedBox(
                      width: itemSize,
                      height: itemSize,
                      child: _MobileMenuCategoryTile(
                        imageUrl: row[i].iconUrl ?? row[i].imageUrl,
                        label: row[i].name,
                        onTap: () => onTap(row[i]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  List<List<MenuCategory>> _chunkCategories(
    List<MenuCategory> list,
    int chunkSize,
  ) {
    final chunks = <List<MenuCategory>>[];
    for (var i = 0; i < list.length; i += chunkSize) {
      final end = (i + chunkSize < list.length) ? i + chunkSize : list.length;
      chunks.add(list.sublist(i, end));
    }
    return chunks;
  }
}

class _MobileMenuCategoryTile extends StatelessWidget {
  const _MobileMenuCategoryTile({
    required this.imageUrl,
    required this.label,
    required this.onTap,
  });

  final String? imageUrl;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: context.colors.surfaceAlt,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url != null && url.isNotEmpty)
              ImageLoader(
                imageUrl: url,
                width: double.infinity,
                height: double.infinity,
                errorIcon: Icons.category,
              )
            else
              Center(
                child: Icon(
                  Icons.category,
                  size: 24,
                  color: context.colors.textMuted,
                ),
              ),
            // Текст поверх (градиент + label)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x73000000), Color(0x00000000)],
                  ),
                ),
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  softWrap: true,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: -0.2,
                    shadows: [
                      Shadow(
                        color: Color(0x66000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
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
}
