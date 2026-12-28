import 'dart:async';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/product_detail.dart';
import 'package:beauty_rosha/providers/waitlist_provider.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/profile/widgets/waitlist_empty_view.dart';
import 'package:beauty_rosha/screens/profile/widgets/waitlist_header.dart';
import 'package:beauty_rosha/screens/profile/widgets/waitlist_search_field.dart';
import 'package:beauty_rosha/screens/profile/widgets/waitlist_selection_bar.dart';
import 'package:beauty_rosha/screens/profile/widgets/waitlist_sort_sheet.dart';
import 'package:beauty_rosha/services/waitlist_service.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:beauty_rosha/widgets/waitlist/waitlist_item.dart';
// lib/screens/profile/waitlist_screen.dart
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

/// Лист ожидания (товары).
class WaitlistScreen extends StatefulWidget {
  /// Создаёт экран.
  const WaitlistScreen({super.key});

  @override
  State<WaitlistScreen> createState() => _WaitlistScreenState();
}

class _WaitlistScreenState extends State<WaitlistScreen>
    with WidgetsBindingObserver {
  static const _logTag = 'WaitlistScreen';

  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;
  bool _hasMore = true;
  int _page = 1;
  bool _initialLoad = true;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  String _sort = 'date_desc';

  final Set<int> _selectedIds = {};
  bool get _allSelected =>
      _items.isNotEmpty && _selectedIds.length == _items.length;

  final Map<int, List<ProductCrossSell>> _crossSellsMap = {};

  final List<Map<String, String>> _sortOptions = [
    {'key': 'date_desc', 'label': 'Последние добавленные'},
    {'key': 'date_asc', 'label': 'Сначала старые'},
    {'key': 'price_asc', 'label': 'Дешевле'},
    {'key': 'price_desc', 'label': 'Дороже'},
    {'key': 'in_stock', 'label': 'В наличии'},
    {'key': 'out_of_stock', 'label': 'Не в наличии'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    MainShell.tabNotifier.addListener(_onTabChanged);
    _loadItems();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    MainShell.tabNotifier.removeListener(_onTabChanged);
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted) return;
    if (MainShell.tabNotifier.value == 3) {
      _loadItems(refresh: true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadItems(refresh: true);
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 400) {
      _loadItems();
    }
  }

  Future<void> _loadItems({bool refresh = false}) async {
    if (!_initialLoad && !refresh && (!_hasMore || _isLoading)) return;
    if (refresh) {
      _page = 1;
      _hasMore = true;
      _initialLoad = true;
      _items = [];
      _selectedIds.clear();
      _crossSellsMap.clear();
    }
    setState(() => _isLoading = true);

    final result = await WaitlistService.getItems(
      page: _page,
      search: _searchController.text.isNotEmpty ? _searchController.text : null,
      sort: _sort,
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadItems(page=$_page) failed: ${result.errorOrNull?.message}',
      );
      setState(() {
        _isLoading = false;
        _initialLoad = false;
      });
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() {
        _isLoading = false;
        _initialLoad = false;
      });
      return;
    }

    final itemsRaw = data['items'];
    final items = itemsRaw is List
        ? itemsRaw.whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];

    setState(() {
      if (_page == 1) {
        _items = items;
      } else {
        _items.addAll(items);
      }
      _hasMore = asBool(data['has_more']) ?? false;
      if (_hasMore) _page++;
      _isLoading = false;
      _initialLoad = false;
    });

    final newIds = items
        .map<int?>((i) {
          final id = i['id'];
          if (id is int) return id;
          if (id is String) return int.tryParse(id);
          return null;
        })
        .whereType<int>()
        .toList();

    if (newIds.isNotEmpty) {
      unawaited(_loadCrossSells(newIds));
    }

    final waitlistProvider = context.read<WaitlistProvider>();
    for (final item in items) {
      final id = item['id'];
      if (id is int) {
        waitlistProvider.setInWaitlist(id, value: true);
      }
    }
  }

  Future<void> _loadCrossSells(List<int> productIds) async {
    final result = await WaitlistService.getCrossSells(productIds);

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadCrossSells failed: ${result.errorOrNull?.message}',
      );
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return;

    setState(() {
      data.forEach((key, value) {
        final pid = int.tryParse(key.toString()) ?? 0;
        if (pid > 0 && value is List) {
          _crossSellsMap[pid] = value
              .whereType<Map<String, dynamic>>()
              .map(ProductCrossSell.fromJson)
              .toList();
        }
      });
    });
  }

  void _toggleSelectAll() {
    setState(() {
      if (_allSelected) {
        _selectedIds.clear();
      } else {
        _selectedIds.addAll(
          _items.map((i) => i['id']).whereType<int>().toList(),
        );
      }
    });
  }

  void _toggleItem(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  Future<void> _removeSelected() async {
    if (_selectedIds.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Удалить выбранные?'),
        content: Text(
          '${_selectedIds.length} товаров будет удалено из листа ожидания',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Отмена',
              style: TextStyle(color: context.colors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Удалить',
              style: TextStyle(
                color: context.colors.brand,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    if (!mounted) return;

    final toRemove = _selectedIds.toList();
    await WaitlistService.removeBatch(toRemove);

    if (!mounted) return;

    setState(() {
      _items.removeWhere((i) => toRemove.contains(i['id'] as int));
      _selectedIds.clear();
    });
    unawaited(context.read<WaitlistProvider>().loadCount());
  }

  void _shareSelected() {
    if (_selectedIds.isEmpty) return;
    final selected = _items
        .where((i) => _selectedIds.contains(i['id'] as int))
        .toList();
    final text = selected
        .map((i) {
          final name = i['name'] ?? '';
          final slug = i['slug'] ?? '';
          return '$name — ${ApiConfig.baseUrl}/product/$slug';
        })
        .join('\n');
    SharePlus.instance.share(ShareParams(text: text));
  }

  Future<void> _removeItem(int productId) async {
    await WaitlistService.remove(productId);

    if (!mounted) return;

    setState(() {
      _items.removeWhere((i) => i['id'] == productId);
      _selectedIds.remove(productId);
    });
    unawaited(context.read<WaitlistProvider>().loadCount());
  }

  void _shareItem(Map<String, dynamic> item) {
    final name = item['name'] ?? '';
    final slug = item['slug'] ?? '';
    final url = '${ApiConfig.baseUrl}/product/$slug';
    SharePlus.instance.share(ShareParams(text: '$name — $url'));
  }

  void _showSortSheet() {
    showWaitlistSortSheet(
      context: context,
      currentSort: _sort,
      options: _sortOptions,
      onSelected: (key) {
        setState(() => _sort = key);
        _loadItems(refresh: true);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: context.colors.surfaceAlt,
      body: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: topPadding + 48),
                Expanded(
                  child: _isLoading && _items.isEmpty
                      ? Center(
                          child: CircularProgressIndicator(
                            color: context.colors.brand,
                          ),
                        )
                      : _items.isEmpty
                      ? WaitlistEmptyView(
                          searchController: _searchController,
                          onRefresh: () => _loadItems(refresh: true),
                        )
                      : RefreshIndicator(
                          onRefresh: () => _loadItems(refresh: true),
                          color: context.colors.brand,
                          child: CustomScrollView(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              const SliverToBoxAdapter(
                                child: SizedBox(height: 20),
                              ),
                              SliverToBoxAdapter(
                                child: WaitlistSearchField(
                                  controller: _searchController,
                                  onRefresh: () => _loadItems(refresh: true),
                                ),
                              ),
                              const SliverToBoxAdapter(
                                child: SizedBox(height: 10),
                              ),
                              SliverToBoxAdapter(
                                child: WaitlistSelectionBar(
                                  allSelected: _allSelected,
                                  selectedCount: _selectedIds.length,
                                  onToggleAll: _toggleSelectAll,
                                  onShare: _shareSelected,
                                  onRemove: _removeSelected,
                                ),
                              ),
                              SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    if (index >= _items.length) {
                                      return Padding(
                                        padding: const EdgeInsets.all(20),
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            color: context.colors.brand,
                                          ),
                                        ),
                                      );
                                    }
                                    final item = _items[index];
                                    final pid = item['id'] as int;
                                    final crossSells =
                                        _crossSellsMap[pid] ?? [];
                                    final isSelected = _selectedIds.contains(
                                      pid,
                                    );
                                    return WaitlistItem(
                                      item: item,
                                      crossSells: crossSells,
                                      isSelected: isSelected,
                                      onToggleSelect: () => _toggleItem(pid),
                                      onRemove: () => _removeItem(pid),
                                      onShare: () => _shareItem(item),
                                    );
                                  },
                                  childCount:
                                      _items.length + (_hasMore ? 1 : 0),
                                ),
                              ),
                              SliverPadding(
                                padding: EdgeInsets.only(
                                  bottom: 100 + bottomPadding,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: WaitlistHeader(
              topPadding: topPadding,
              itemCount: _items.length,
              onBack: () => Navigator.pop(context),
              onSortTap: _showSortSheet,
            ),
          ),
          Positioned(
            bottom: bottomPadding + 20,
            right: 40,
            child: ScrollToTopButton(scrollController: _scrollController),
          ),
        ],
      ),
    );
  }
}
