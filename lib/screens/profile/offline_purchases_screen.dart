// lib/screens/profile/offline_purchases_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/profile/offline_purchase_detail_screen.dart';
import 'package:beauty_rosha/screens/profile/widgets/offline_purchase_card.dart';
import 'package:beauty_rosha/screens/profile/widgets/offline_purchases_header.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:material_ui/material_ui.dart';

/// Офлайн-покупки (чеки).
class OfflinePurchasesScreen extends StatefulWidget {
  /// Создаёт экран.
  const OfflinePurchasesScreen({super.key});

  @override
  State<OfflinePurchasesScreen> createState() => _OfflinePurchasesScreenState();
}

class _OfflinePurchasesScreenState extends State<OfflinePurchasesScreen> {
  static const _logTag = 'OfflinePurchasesScreen';

  List<Map<String, dynamic>> _purchases = [];
  bool _isLoading = true;
  bool _hasMore = true;
  int _page = 1;
  final ScrollController _scrollController = ScrollController();
  bool _showScrollToTop = false;

  @override
  void initState() {
    super.initState();
    _loadPurchases();
    _scrollController.addListener(_onScroll);
    _scrollController.addListener(_onScrollForTopButton);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _onScrollForTopButton() {
    final show = _scrollController.hasClients && _scrollController.offset > 300;
    if (show != _showScrollToTop) {
      setState(() => _showScrollToTop = show);
    }
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  Future<void> _refresh() async {
    ApiService.invalidateCache(prefix: '/api/offline-purchases/');

    setState(() {
      _purchases = [];
      _page = 1;
      _hasMore = true;
      _isLoading = true;
    });

    await _loadPurchases();
  }

  Future<void> _loadPurchases() async {
    final result = await ApiService.get(
      '/api/offline-purchases/my-list?page=$_page',
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadPurchases(page=$_page) failed: '
        '${result.errorOrNull?.message}',
      );
      setState(() => _isLoading = false);
      return;
    }

    final data = asMap(result.valueOrNull?['data']);
    if (data == null) {
      setState(() => _isLoading = false);
      return;
    }

    final purchases = asList<Map<String, dynamic>>(data['purchases']) ?? [];

    final pages = asInt(data['pages']) ?? 1;

    setState(() {
      _purchases = purchases;
      _hasMore = _page < pages;
      _isLoading = false;
    });
  }

  Future<void> _loadMore() async {
    if (!_hasMore || _isLoading) return;
    _page++;

    final result = await ApiService.get(
      '/api/offline-purchases/my-list?page=$_page',
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadMore(page=$_page) failed: ${result.errorOrNull?.message}',
      );
      _page--;
      return;
    }

    final data = asMap(result.valueOrNull?['data']);
    if (data == null) {
      _page--;
      return;
    }

    final purchases = asList<Map<String, dynamic>>(data['purchases']) ?? [];

    final pages = asInt(data['pages']) ?? 1;

    setState(() {
      _purchases.addAll(purchases);
      _hasMore = _page < pages;
    });
  }

  List<_GroupedPurchases> _groupByMonth(List<Map<String, dynamic>> purchases) {
    const months = [
      'Январь',
      'Февраль',
      'Март',
      'Апрель',
      'Май',
      'Июнь',
      'Июль',
      'Август',
      'Сентябрь',
      'Октябрь',
      'Ноябрь',
      'Декабрь',
    ];
    final grouped = <String, List<Map<String, dynamic>>>{};

    for (final purchase in purchases) {
      final dateStr = asString(purchase['purchase_date']) ?? '';
      if (dateStr.isEmpty) continue;
      try {
        final date = DateTime.parse(dateStr);
        final key = '${months[date.month - 1]} ${date.year}';
        grouped.putIfAbsent(key, () => []);
        grouped[key]!.add(purchase);
      } on Exception catch (_) {}
    }

    return grouped.entries
        .map(
          (entry) =>
              _GroupedPurchases(header: entry.key, purchases: entry.value),
        )
        .toList();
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
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    color: context.colors.brand,
                    child: _isLoading
                        ? Center(
                            child: CircularProgressIndicator(
                              color: context.colors.brand,
                            ),
                          )
                        : _purchases.isEmpty
                        ? Center(
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                const SizedBox(height: 200),
                                const Text(
                                  '🛒',
                                  style: TextStyle(fontSize: 48),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'У вас пока нет офлайн покупок',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: context.colors.textMuted,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Покупки в магазине появятся здесь',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: context.colors.textDisabled,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                            itemCount: _groupByMonth(_purchases).length,
                            itemBuilder: (context, index) {
                              final group = _groupByMonth(_purchases)[index];
                              return _buildMonthGroup(group);
                            },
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
            child: OfflinePurchasesHeader(
              topPadding: topPadding,
              onBack: () => Navigator.pop(context),
            ),
          ),
          Positioned(
            bottom: bottomPadding > 0 ? bottomPadding + 90 : 106,
            right: 20,
            child: AnimatedOpacity(
              opacity: _showScrollToTop ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: AnimatedSlide(
                offset: _showScrollToTop ? Offset.zero : const Offset(0, 0.5),
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                child: GestureDetector(
                  onTap: _scrollToTop,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: context.colors.brand.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: context.colors.brand.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.keyboard_arrow_up,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthGroup(_GroupedPurchases group) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8, left: 4),
          child: Text(
            group.header,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
        ),
        ...group.purchases.map((purchase) {
          return OfflinePurchaseCard(
            purchase: purchase,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => OfflinePurchaseDetailScreen(
                    purchaseId: asInt(purchase['id']) ?? 0,
                  ),
                ),
              );
            },
          );
        }),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _GroupedPurchases {
  const _GroupedPurchases({required this.header, required this.purchases});
  final String header;
  final List<Map<String, dynamic>> purchases;
}
