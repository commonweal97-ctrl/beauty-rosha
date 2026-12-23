// lib/screens/catalog/widgets/brand_sheet.dart
//
// Нижний лист выбора бренда (вынесен из catalog_screen, общий для catalog/search).

import 'dart:async';
import 'dart:math';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/brand.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:material_ui/material_ui.dart';

/// Нижний лист выбора бренда.
class BrandSheet {
  /// Показывает лист выбора бренда.
  ///
  /// [brands] — список брендов для отображения.
  /// [selectedBrand] — текущий выбранный бренд (null — «Все бренды»).
  /// [onSelect] — колбэк выбора (null — «Все бренды»).
  static Future<void> show(
    BuildContext context, {
    required List<Brand> brands,
    required String? selectedBrand,
    required void Function(String? brand) onSelect,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => _BrandSheetBody(
        brands: brands,
        selectedBrand: selectedBrand,
        onSelect: onSelect,
      ),
    );
  }
}

class _BrandSheetBody extends StatefulWidget {
  const _BrandSheetBody({
    required this.brands,
    required this.selectedBrand,
    required this.onSelect,
  });

  final List<Brand> brands;
  final String? selectedBrand;
  final void Function(String? brand) onSelect;

  @override
  State<_BrandSheetBody> createState() => _BrandSheetBodyState();
}

class _BrandSheetBodyState extends State<_BrandSheetBody> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? widget.brands
        : widget.brands
              .where((b) => b.name.toLowerCase().contains(_query.toLowerCase()))
              .toList();

    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: ColoredBox(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: () {},
          child: DraggableScrollableSheet(
            initialChildSize: 0.7,
            minChildSize: 0.4,
            maxChildSize: 0.9,
            builder: (ctx, scrollController) => Container(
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
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Бренд',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _query = val),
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
                    child: ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: filtered.length + 1,
                      itemBuilder: (_, i) {
                        if (i == 0) {
                          return _BrandTile(
                            name: 'Все бренды',
                            logoUrl: null,
                            isSelected: widget.selectedBrand == null,
                            isAll: true,
                            onTap: () {
                              Navigator.pop(ctx);
                              widget.onSelect(null);
                            },
                          );
                        }
                        final brand = filtered[i - 1];
                        return _BrandTile(
                          name: brand.name,
                          logoUrl: brand.logoUrl,
                          isSelected: widget.selectedBrand == brand.name,
                          isAll: false,
                          onTap: () {
                            Navigator.pop(ctx);
                            widget.onSelect(brand.name);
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
  }
}

class _BrandTile extends StatelessWidget {
  const _BrandTile({
    required this.name,
    required this.logoUrl,
    required this.isSelected,
    required this.isAll,
    required this.onTap,
  });

  final String name;
  final String? logoUrl;
  final bool isSelected;
  final bool isAll;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isSelected
                  ? context.colors.brand.withValues(alpha: 0.1)
                  : context.colors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: isAll
                  ? Icon(
                      Icons.grid_view,
                      size: 20,
                      color: isSelected
                          ? context.colors.brand
                          : context.colors.textMuted,
                    )
                  : (logoUrl != null && logoUrl!.isNotEmpty
                        ? ImageLoader(
                            imageUrl: logoUrl,
                            width: 32,
                            height: 32,
                            borderRadius: 8,
                            errorIcon: Icons.business,
                            errorIconSize: 12,
                          )
                        : Text(
                            name.isNotEmpty
                                ? name
                                      .substring(0, min(2, name.length))
                                      .toUpperCase()
                                : '?',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? context.colors.brand
                                  : context.colors.textMuted,
                            ),
                          )),
            ),
          ),
          title: Text(
            name,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected
                  ? context.colors.brand
                  : context.colors.textPrimary,
            ),
          ),
          trailing: isSelected
              ? Icon(Icons.check, color: context.colors.brand)
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
