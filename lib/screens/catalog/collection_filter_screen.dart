// lib/screens/catalog/collection_filter_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/services/filters_service.dart';
import 'package:material_ui/material_ui.dart';

/// Полноэкранный выбор коллекции (как BrandFilterScreen).
/// Коллекции — с сервера (FiltersService.collections) по текущим фильтрам.
class CollectionFilterScreen extends StatefulWidget {
  /// Создаёт [CollectionFilterScreen].
  const CollectionFilterScreen({
    super.key,
    this.selected,
    this.brand,
    this.categoryId,
    this.priceFrom,
    this.priceTo,
    this.stock,
    this.q,
  });

  /// Выбранная коллекция (null = все).
  final String? selected;

  /// Бренд (для фильтра коллекций).
  final String? brand;

  /// ID категории.
  final int? categoryId;

  /// Цена от.
  final double? priceFrom;

  /// Цена до.
  final double? priceTo;

  /// Наличие.
  final String? stock;

  /// Поисковый запрос.
  final String? q;

  @override
  State<CollectionFilterScreen> createState() => _CollectionFilterScreenState();
}

class _CollectionFilterScreenState extends State<CollectionFilterScreen> {
  String? _selected;
  String _query = '';
  late Future<List<String>> _future;

  @override
  void initState() {
    super.initState();
    _selected = widget.selected;
    _future =
        FiltersService.collections(
          brand: widget.brand,
          categoryId: widget.categoryId,
          priceFrom: widget.priceFrom,
          priceTo: widget.priceTo,
          stock: widget.stock,
          q: widget.q,
        ).then(
          (list) => list
              .map((m) => (m['name'] ?? '').toString())
              .where((s) => s.isNotEmpty)
              .toList(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: _future,
      builder: (context, snap) {
        final all = snap.data ?? [];
        final collections = _query.isEmpty
            ? all
            : all
                  .where((c) => c.toLowerCase().contains(_query.toLowerCase()))
                  .toList();
        return _buildScaffold(context, collections, snap.connectionState);
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    List<String> collections,
    ConnectionState state,
  ) {
    return Scaffold(
      backgroundColor: context.colors.surface,
      appBar: AppBar(
        backgroundColor: context.colors.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.colors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Коллекция',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: context.colors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Поиск коллекции...',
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
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          Expanded(
            child: state == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : collections.isEmpty
                ? Center(
                    child: Text(
                      'Коллекции не найдены',
                      style: TextStyle(color: context.colors.textMuted),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => _selected = null),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: _selected == null
                                    ? context.colors.brandLight
                                    : context.colors.surfaceAlt,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _selected == null
                                      ? context.colors.brand
                                      : Colors.transparent,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Все коллекции',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: _selected == null
                                            ? context.colors.brand
                                            : context.colors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  if (_selected == null)
                                    Icon(
                                      Icons.check,
                                      size: 18,
                                      color: context.colors.brand,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        ...collections.map(
                          (name) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _collectionRow(
                              name,
                              _selected == name,
                              () => setState(() => _selected = name),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              12 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              color: context.colors.surface,
              border: Border(top: BorderSide(color: context.colors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _selected = null),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      side: BorderSide.none,
                    ),
                    child: Text(
                      'Сбросить',
                      style: TextStyle(
                        color: context.colors.textSecondary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, _selected ?? ''),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.colors.brand,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Применить',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _collectionRow(String name, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? context.colors.brandLight
              : context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? context.colors.brand : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: isSelected
                      ? context.colors.brand
                      : context.colors.textSecondary,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check, size: 18, color: context.colors.brand),
          ],
        ),
      ),
    );
  }
}
