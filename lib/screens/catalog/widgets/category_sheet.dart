// lib/screens/catalog/widgets/category_sheet.dart
//
// Нижний лист выбора категории (вынесен из catalog_screen).

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/category.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Содержимое нижнего листа выбора категории.
class CategorySheetContent extends StatefulWidget {
  /// Создаёт содержимое листа выбора категории.
  const CategorySheetContent({
    required this.currentCategoryId,
    required this.allCategories,
    required this.onSelect,
    super.key,
  });

  /// ID текущей выбранной категории (null — «Все»).
  final int? currentCategoryId;

  /// Все категории для отображения в листе.
  final List<Category> allCategories;

  /// Колбэк выбора категории (null — «Все»).
  final void Function(int?) onSelect;

  @override
  State<CategorySheetContent> createState() => CategorySheetContentState();
}

/// Состояние [CategorySheetContent].
class CategorySheetContentState extends State<CategorySheetContent> {
  static const _logTag = 'CategorySheet';

  final TextEditingController _searchController = TextEditingController();
  final Map<int, List<Category>> _subcategoriesCache = {};
  final Map<int, bool> _loadingSubcategories = {};
  List<Category> _filteredCategories = [];
  final Map<int, bool> _expandedCategories = {};

  @override
  void initState() {
    super.initState();
    _filteredCategories = widget.allCategories;
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredCategories = widget.allCategories;
      } else {
        _filteredCategories = widget.allCategories
            .where((cat) => cat.name.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  Future<void> _toggleExpand(int parentId) async {
    if (_subcategoriesCache.containsKey(parentId)) {
      setState(() {
        _expandedCategories[parentId] =
            !(_expandedCategories[parentId] ?? false);
      });
      return;
    }

    setState(() => _loadingSubcategories[parentId] = true);

    final result = await ApiService.get(
      '/api/mobile-menu/subcategories?parent_id=$parentId',
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'toggleExpand($parentId) failed: ${result.errorOrNull?.message}',
      );
      setState(() => _loadingSubcategories[parentId] = false);
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() => _loadingSubcategories[parentId] = false);
      return;
    }

    final subJson =
        asList<Map<String, dynamic>>(asMap(data)?['subcategories']) ?? [];

    setState(() {
      _subcategoriesCache[parentId] = subJson
          .whereType<Map<String, dynamic>>()
          .map(Category.fromJson)
          .toList();
      _expandedCategories[parentId] = true;
      _loadingSubcategories[parentId] = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: ColoredBox(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: () {},
          child: DraggableScrollableSheet(
            initialChildSize: 0.75,
            minChildSize: 0.4,
            maxChildSize: 0.95,
            builder: (ctx, scrollController) => Container(
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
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
                        Text(
                          'Категория',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: context.colors.surfaceAlt,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Поиск категорий...',
                              hintStyle: TextStyle(
                                color: context.colors.textDisabled,
                                fontSize: 15,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: context.colors.textDisabled,
                                size: 22,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                            style: TextStyle(
                              fontSize: 15,
                              color: context.colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _filteredCategories.isEmpty
                        ? Center(
                            child: Text(
                              'Категории не найдены',
                              style: TextStyle(color: context.colors.textMuted),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: _filteredCategories.length + 1,
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                final isSelected =
                                    widget.currentCategoryId == null;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: ListTile(
                                      leading: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? context.colors.brand
                                              : context.colors.surfaceAlt,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.grid_view,
                                          size: 20,
                                          color: isSelected
                                              ? Colors.white
                                              : context.colors.textMuted,
                                        ),
                                      ),
                                      title: Text(
                                        'Все категории',
                                        style: TextStyle(
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          fontSize: 15,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      trailing: isSelected
                                          ? Icon(
                                              Icons.check,
                                              color: context.colors.brand,
                                            )
                                          : null,
                                      onTap: () => widget.onSelect(null),
                                    ),
                                  ),
                                );
                              }

                              final parent = _filteredCategories[index - 1];
                              final isSelected =
                                  widget.currentCategoryId == parent.id;
                              final isExpanded =
                                  _expandedCategories[parent.id] ?? false;
                              final isLoading =
                                  _loadingSubcategories[parent.id] ?? false;
                              final subs = _subcategoriesCache[parent.id];

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Material(
                                    color: Colors.transparent,
                                    child: ListTile(
                                      leading: _buildLeading(
                                        parent,
                                        isSelected,
                                      ),
                                      title: Text(
                                        parent.name,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? context.colors.brand
                                              : context.colors.textPrimary,
                                        ),
                                      ),
                                      trailing: isLoading
                                          ? SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: context.colors.brand,
                                              ),
                                            )
                                          : Icon(
                                              isExpanded
                                                  ? Icons.keyboard_arrow_up
                                                  : Icons.keyboard_arrow_down,
                                              size: 20,
                                              color:
                                                  context.colors.textDisabled,
                                            ),
                                      onTap: () {
                                        if (isSelected) {
                                          widget.onSelect(null);
                                        } else {
                                          widget.onSelect(parent.id);
                                        }
                                      },
                                    ),
                                  ),
                                  if (isSelected && !isExpanded && !isLoading)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: 52,
                                        bottom: 4,
                                      ),
                                      child: GestureDetector(
                                        onTap: () => _toggleExpand(parent.id),
                                        child: Text(
                                          'Показать подкатегории',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: context.colors.brand
                                                .withValues(alpha: 0.7),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (isExpanded && subs != null)
                                    ...subs.map((sub) {
                                      final isSubSelected =
                                          widget.currentCategoryId == sub.id;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          left: 16,
                                        ),
                                        child: Material(
                                          color: Colors.transparent,
                                          child: ListTile(
                                            dense: true,
                                            leading: _buildSmallLeading(sub),
                                            title: Text(
                                              sub.name,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: isSubSelected
                                                    ? FontWeight.w600
                                                    : FontWeight.w400,
                                                color: isSubSelected
                                                    ? context.colors.brand
                                                    : context
                                                          .colors
                                                          .textPrimary,
                                              ),
                                            ),
                                            trailing: isSubSelected
                                                ? Icon(
                                                    Icons.check,
                                                    color: context.colors.brand,
                                                    size: 18,
                                                  )
                                                : null,
                                            onTap: () =>
                                                widget.onSelect(sub.id),
                                          ),
                                        ),
                                      );
                                    }),
                                  const SizedBox(height: 4),
                                ],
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
  }

  Widget _buildLeading(Category cat, bool isSelected) {
    final url = (cat.iconUrl != null && cat.iconUrl!.isNotEmpty)
        ? cat.iconUrl
        : cat.imageUrl;
    if (url != null && url.isNotEmpty) {
      return ImageLoader(
        imageUrl: url,
        width: 36,
        height: 36,
        borderRadius: 10,
        errorIcon: Icons.category,
        errorIconSize: 15,
      );
    }
    return _buildDefaultLeading(cat.name, isSelected);
  }

  Widget _buildSmallLeading(Category cat) {
    final url = (cat.iconUrl != null && cat.iconUrl!.isNotEmpty)
        ? cat.iconUrl
        : cat.imageUrl;
    if (url != null && url.isNotEmpty) {
      return ImageLoader(
        imageUrl: url,
        width: 32,
        height: 32,
        borderRadius: 8,
        errorIcon: Icons.category,
        errorIconSize: 13,
      );
    }
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          cat.name.isNotEmpty ? cat.name[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.colors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultLeading(String name, bool isSelected) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: isSelected ? context.colors.brand : context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : context.colors.textMuted,
          ),
        ),
      ),
    );
  }
}
