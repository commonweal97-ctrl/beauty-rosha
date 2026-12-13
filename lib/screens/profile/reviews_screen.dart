// lib/screens/profile/reviews_screen.dart
import 'dart:async';
import 'dart:math';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/bonus_logo_icon.dart';
import 'package:beauty_rosha/widgets/common/skeleton_box.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:beauty_rosha/widgets/rate_product_sheet.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Мои отзывы (вкладки: товары/вопросы).
class ReviewsScreen extends StatefulWidget {
  /// Создаёт экран.
  const ReviewsScreen({super.key, this.initialTab = 0});

  /// Начальная вкладка.
  final int initialTab;

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen>
    with SingleTickerProviderStateMixin {
  static const _logTag = 'ReviewsScreen';

  late TabController _tabController;
  List<Map<String, dynamic>> _reviews = [];
  List<Map<String, dynamic>> _toRate = [];
  bool _isLoading = true;

  final ScrollController _reviewsScrollController = ScrollController();
  final ScrollController _toRateScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _tabController.addListener(_onTabChanged);
    _loadData();
  }

  void _onTabChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _reviewsScrollController.dispose();
    _toRateScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final result = await ApiService.get('/api/reviews/my', forceRefresh: true);

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadData failed: ${result.errorOrNull?.message}',
      );
      setState(() => _isLoading = false);
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() => _isLoading = false);
      return;
    }

    final reviewsRaw = data['reviews'];
    final toRateRaw = data['to_rate'];

    setState(() {
      _reviews = reviewsRaw is List
          ? reviewsRaw.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];
      _toRate = toRateRaw is List
          ? toRateRaw.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];
      _isLoading = false;
    });
  }

  String _imageUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return '${ApiConfig.baseUrl}/$url';
  }

  ScrollController _getCurrentScrollController() {
    switch (_tabController.index) {
      case 0:
        return _reviewsScrollController;
      case 1:
        return _toRateScrollController;
      default:
        return _reviewsScrollController;
    }
  }

  Widget _buildToRateTabWidget() {
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(
            text: 'Ждут оценки',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          TextSpan(
            text: ' ${_toRate.length}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }

  String _receivedText(String date) {
    if (date.length >= 10) {
      return 'Получен: ${date.substring(0, 10)}';
    }
    return 'Получен: Офлайн-покупка';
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
                SizedBox(height: topPadding + 48 + 46),
                const SizedBox(height: 12),
                Expanded(
                  child: _isLoading
                      ? ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
                          itemCount: 4,
                          itemBuilder: (_, _) => const _ReviewCardSkeleton(),
                        )
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildReviewsTab(),
                            _buildToRateTab(),
                            const _QuestionsTab(),
                          ],
                        ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: PhysicalModel(
              color: context.colors.surface,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: topPadding, bottom: 4),
                    child: Row(
                      children: [
                        const SizedBox(width: 8),
                        IconButton(
                          icon: Icon(
                            Icons.arrow_back,
                            color: context.colors.error,
                            size: 22,
                          ),
                          onPressed: () => Navigator.pop(context),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 40,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Отзывы и вопросы',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: context.colors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  TabBar(
                    controller: _tabController,
                    indicator: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.transparent, width: 0),
                      ),
                    ),
                    indicatorWeight: 0,
                    dividerColor: Colors.transparent,
                    labelColor: context.colors.textPrimary,
                    unselectedLabelColor: context.colors.textMuted,
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    tabs: [
                      Tab(text: 'Отзывы ${_reviews.length}'),
                      Tab(child: _buildToRateTabWidget()),
                      const Tab(text: 'Вопросы'),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: bottomPadding + 20,
            right: 40,
            child: ScrollToTopButton(
              key: ValueKey('scroll_to_top_${_tabController.index}'),
              scrollController: _getCurrentScrollController(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsTab() {
    if (_reviews.isEmpty) {
      return Center(
        child: Text(
          'У вас пока нет отзывов',
          style: TextStyle(color: context.colors.textMuted),
        ),
      );
    }
    return RefreshIndicator(
      color: context.colors.brand,
      onRefresh: _loadData,
      child: ListView.builder(
        controller: _reviewsScrollController,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
        itemCount: _reviews.length,
        itemBuilder: (context, index) => _buildReviewCard(_reviews[index]),
      ),
    );
  }

  Widget _buildToRateTab() {
    if (_toRate.isEmpty) {
      return Center(
        child: Text(
          'Нет товаров для оценки',
          style: TextStyle(color: context.colors.textMuted),
        ),
      );
    }
    return RefreshIndicator(
      color: context.colors.brand,
      onRefresh: _loadData,
      child: ListView.builder(
        controller: _toRateScrollController,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
        itemCount: _toRate.length,
        itemBuilder: (context, index) => _buildToRateCard(_toRate[index]),
      ),
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> review) {
    final brand = asString(review['brand']) ?? 'Без бренда';
    final name = asString(review['name']) ?? '';
    final date = asString(review['created_at']) ?? '';
    final rating = asInt(review['rating']) ?? 0;
    final image =
        asString(review['main_image_card']) ?? asString(review['main_image']);
    final slug =
        asString(review['product_slug']) ?? asString(review['slug']) ?? '';
    final bonusAmount = asInt(review['bonus_amount']) ?? 0;
    final reviewId = asInt(review['id']) ?? 0;
    final status = asString(review['status']) ?? 'pending';

    final priceValue = asDouble(review['price']) ?? 0;
    final price = priceValue;

    String statusText;
    Color statusColor;
    switch (status) {
      case 'approved':
        statusText = 'Опубликован';
        statusColor = const Color(0xFF2e7d32);
      case 'pending':
        statusText = 'На проверке';
        statusColor = const Color(0xFFf59e0b);
      case 'rejected':
        statusText = 'Нарушает правила';
        statusColor = const Color(0xFFc62828);
      default:
        statusText = 'На проверке';
        statusColor = const Color(0xFFf59e0b);
    }

    return GestureDetector(
      onTap: slug.isNotEmpty
          ? () {
              MainShell.push<void>(context, ProductDetailScreen(slug: slug));
            }
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.colors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 96,
                height: 128,
                child: image != null
                    ? CachedNetworkImage(
                        imageUrl: _imageUrl(image),
                        fit: BoxFit.cover,
                        placeholder: (_, _) =>
                            Container(color: context.colors.surfaceAlt),
                        errorWidget: (_, _, _) =>
                            Container(color: context.colors.surfaceAlt),
                      )
                    : Container(color: context.colors.surfaceAlt),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          brand,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (bonusAmount > 0) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: context.colors.brandLight,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: context.colors.brand.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const BonusLogoIcon(size: 28),
                                  const SizedBox(width: 4),
                                  Text(
                                    '+$bonusAmount',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: context.colors.brand,
                                      height: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          GestureDetector(
                            onTap: () {
                              Map<String, dynamic> editItem;

                              if (price < 300 && price > 0) {
                                editItem = <String, dynamic>{
                                  ...review,
                                  'id': asInt(review['product_id']) ?? 0,
                                  'name': asString(review['name']) ?? '',
                                  'brand':
                                      asString(review['brand']) ?? 'Без бренда',
                                  'main_image':
                                      asString(review['main_image']) ?? '',
                                  'order_date':
                                      asString(review['created_at']) ?? '',
                                  'price': price,
                                  'max_bonus': 10,
                                  'review_id': reviewId,
                                  'existing_rating': rating,
                                  'existing_text':
                                      asString(review['text']) ?? '',
                                  'existing_pros':
                                      asString(review['pros']) ?? '',
                                  'existing_cons':
                                      asString(review['cons']) ?? '',
                                  'existing_photos':
                                      asList<String>(review['images']) ?? [],
                                  'existing_video': asString(review['video']),
                                  'is_edit': true,
                                  'comment_bonus': 0,
                                  'photo_bonus': 5,
                                  'video_bonus': 5,
                                };
                              } else {
                                final maxBonus = price > 0
                                    ? min(200, (price * 0.05).floor())
                                    : 0;
                                final commentBonus = price >= 300
                                    ? min(50, max(5, (price * 0.01).floor()))
                                    : 0;
                                final photoBonus = price > 0
                                    ? min(50, max(5, (price * 0.01).floor()))
                                    : 0;
                                final videoBonus = price > 0
                                    ? min(100, max(5, (price * 0.02).floor()))
                                    : 0;

                                editItem = <String, dynamic>{
                                  ...review,
                                  'id': asInt(review['product_id']) ?? 0,
                                  'name': asString(review['name']) ?? '',
                                  'brand':
                                      asString(review['brand']) ?? 'Без бренда',
                                  'main_image':
                                      asString(review['main_image']) ?? '',
                                  'order_date':
                                      asString(review['created_at']) ?? '',
                                  'price': price,
                                  'max_bonus': maxBonus,
                                  'review_id': reviewId,
                                  'existing_rating': rating,
                                  'existing_text':
                                      asString(review['text']) ?? '',
                                  'existing_pros':
                                      asString(review['pros']) ?? '',
                                  'existing_cons':
                                      asString(review['cons']) ?? '',
                                  'existing_photos':
                                      asList<String>(review['images']) ?? [],
                                  'existing_video': asString(review['video']),
                                  'is_edit': true,
                                  'comment_bonus': commentBonus,
                                  'photo_bonus': photoBonus,
                                  'video_bonus': videoBonus,
                                };
                              }

                              RateProductSheet.show(
                                context,
                                editItem,
                                _loadData,
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: context.colors.surfaceAlt,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: context.colors.border,
                                ),
                              ),
                              child: Text(
                                'Править',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    date.length >= 10 ? date.substring(0, 10) : date,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      ...List.generate(
                        5,
                        (i) => Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: Icon(
                            Icons.star,
                            size: 28,
                            color: i < rating
                                ? context.colors.warning
                                : context.colors.border,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToRateCard(Map<String, dynamic> item) {
    final brand = asString(item['brand']) ?? 'Без бренда';
    final name = asString(item['name']) ?? '';
    final date = asString(item['order_date']) ?? '';
    final image =
        asString(item['main_image_card']) ?? asString(item['main_image']);
    final slug = asString(item['product_slug']) ?? asString(item['slug']) ?? '';

    final maxBonus = asInt(item['max_bonus']) ?? 0;
    final commentBonus = asInt(item['comment_bonus']) ?? 0;
    final photoBonus = asInt(item['photo_bonus']) ?? 0;
    final videoBonus = asInt(item['video_bonus']) ?? 0;

    final itemWithBonuses = <String, dynamic>{
      ...item,
      'comment_bonus': commentBonus,
      'photo_bonus': photoBonus,
      'video_bonus': videoBonus,
    };

    return GestureDetector(
      onTap: slug.isNotEmpty
          ? () {
              MainShell.push<void>(context, ProductDetailScreen(slug: slug));
            }
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.colors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 96,
                height: 128,
                child: image != null
                    ? CachedNetworkImage(
                        imageUrl: _imageUrl(image),
                        fit: BoxFit.cover,
                        placeholder: (_, _) =>
                            Container(color: context.colors.surfaceAlt),
                        errorWidget: (_, _, _) =>
                            Container(color: context.colors.surfaceAlt),
                      )
                    : Container(color: context.colors.surfaceAlt),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          brand,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (maxBonus > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.brandLight,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: context.colors.brand.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const BonusLogoIcon(size: 32),
                              const SizedBox(width: 6),
                              Text(
                                '$maxBonus',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: context.colors.brand,
                                  height: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _receivedText(date),
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () async {
                      final result = await RateProductSheet.show(
                        context,
                        itemWithBonuses,
                        _loadData,
                      );
                      if (result ?? false) {
                        unawaited(_loadData());
                      }
                    },
                    child: Row(
                      children: List.generate(
                        5,
                        (i) => Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.star,
                            size: 32,
                            color: context.colors.border,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionsTab extends StatefulWidget {
  const _QuestionsTab();

  @override
  State<_QuestionsTab> createState() => _QuestionsTabState();
}

class _QuestionsTabState extends State<_QuestionsTab> {
  static const _logTag = 'QuestionsTab';

  List<Map<String, dynamic>> _questions = [];
  bool _isLoading = true;
  String _filter = 'all';
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() => _isLoading = true);

    final params = <String, String>{'filter': _filter};
    if (_search.isNotEmpty) params['search'] = _search;
    final uri = Uri.https('', '/api/questions/my', params);

    final result = await ApiService.get('${uri.path}?${uri.query}');

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadQuestions failed: ${result.errorOrNull?.message}',
      );
      setState(() => _isLoading = false);
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() => _isLoading = false);
      return;
    }

    final questionsRaw = data['questions'];

    setState(() {
      _questions = questionsRaw is List
          ? questionsRaw.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];
      _isLoading = false;
    });
  }

  String _imageUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return '${ApiConfig.baseUrl}/$url';
  }

  void _showQuestionDetail(Map<String, dynamic> q) {
    final brand = asString(q['brand']) ?? 'Без бренда';
    final name = asString(q['product_name']) ?? '';
    final text = asString(q['text']) ?? '';
    final answer = asString(q['answer']) ?? '';
    final date = asString(q['created_at']) ?? '';
    final image = asString(q['main_image_card']) ?? asString(q['main_image']);
    final slug = asString(q['product_slug']) ?? '';
    final statusClass = answer.isNotEmpty ? 'answered' : 'waiting';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (ctx, scrollController) => Container(
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  border: Border(
                    bottom: BorderSide(color: context.colors.surfaceAlt),
                  ),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(
                        imageUrl: _imageUrl(image),
                        width: 44,
                        height: 58,
                        fit: BoxFit.cover,
                        placeholder: (_, _) =>
                            Container(color: context.colors.surfaceAlt),
                        errorWidget: (_, _, _) =>
                            Container(color: context.colors.surfaceAlt),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            brand,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.textMuted,
                            ),
                          ),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: context.colors.surfaceAlt,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.close,
                          size: 18,
                          color: context.colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: statusClass == 'answered'
                              ? const Color(0xFFE8F5E9)
                              : context.colors.brandLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              statusClass == 'answered'
                                  ? 'Ответ видят все'
                                  : 'Ждёт ответа',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: statusClass == 'answered'
                                    ? context.colors.success
                                    : context.colors.brand,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              statusClass == 'answered'
                                  ? 'Другие покупатели смогут прочитать его '
                                        'в карточке товара'
                                  : 'Продавец получит ваш вопрос и постарается '
                                        'ответить в течение 3 дней',
                              style: TextStyle(
                                fontSize: 12,
                                color: context.colors.textMuted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        date.length >= 10 ? date.substring(0, 10) : date,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.colors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 16,
                          color: context.colors.textPrimary,
                          height: 1.5,
                        ),
                      ),
                      if (answer.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: context.colors.surfaceAlt,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ответ магазина',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.success,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                answer,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: context.colors.textSecondary,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: 12 + MediaQuery.of(context).padding.bottom,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  border: Border(
                    top: BorderSide(color: context.colors.surfaceAlt),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (slug.isNotEmpty) {
                        MainShell.push<void>(
                          context,
                          ProductDetailScreen(slug: slug),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.colors.brand,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Перейти к товару',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: [
              GestureDetector(
                onTap: _showFilterMenu,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.colors.border),
                  ),
                  child: Row(
                    children: [
                      Text(
                        _filter == 'all'
                            ? 'Все вопросы'
                            : _filter == 'with_answer'
                            ? 'С ответом'
                            : 'Без ответа',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_drop_down,
                        size: 18,
                        color: context.colors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.colors.border),
                  ),
                  child: TextField(
                    onSubmitted: (value) {
                      _search = value;
                      _loadQuestions();
                    },
                    decoration: InputDecoration(
                      hintText: 'Поиск по товарам...',
                      hintStyle: TextStyle(
                        fontSize: 14,
                        color: context.colors.textMuted,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 18,
                        color: context.colors.brand,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? Center(
                  child: CircularProgressIndicator(color: context.colors.brand),
                )
              : _questions.isEmpty
              ? Center(
                  child: Text(
                    'Вопросы не найдены',
                    style: TextStyle(color: context.colors.textMuted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
                  itemCount: _questions.length,
                  itemBuilder: (context, index) =>
                      _buildQuestionCard(_questions[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> q) {
    final hasAnswer = asString(q['answer']) != null;
    final statusClass = hasAnswer ? 'answered' : 'waiting';
    final statusLabel = hasAnswer ? 'Отвечен' : 'Ждёт ответа';
    final name = asString(q['product_name']) ?? '';
    final text = asString(q['text']) ?? '';
    final answer = asString(q['answer']) ?? '';
    final date = asString(q['created_at']) ?? '';
    final image = asString(q['main_image_card']) ?? asString(q['main_image']);

    return GestureDetector(
      onTap: () => _showQuestionDetail(q),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.colors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 56,
                height: 74,
                child: image != null
                    ? CachedNetworkImage(
                        imageUrl: _imageUrl(image),
                        fit: BoxFit.cover,
                        placeholder: (_, _) =>
                            Container(color: context.colors.surfaceAlt),
                        errorWidget: (_, _, _) =>
                            Container(color: context.colors.surfaceAlt),
                      )
                    : Container(color: context.colors.surfaceAlt),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusClass == 'answered'
                          ? const Color(0xFFE8F5E9)
                          : context.colors.brandLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusClass == 'answered'
                            ? context.colors.success
                            : context.colors.brand,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  if (answer.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.colors.surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ответ магазина',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.colors.success,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            answer,
                            style: TextStyle(
                              fontSize: 13,
                              color: context.colors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    date.length >= 10 ? date.substring(0, 10) : date,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterMenu() {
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
            _buildFilterOption('Все вопросы', 'all'),
            _buildFilterOption('С ответом', 'with_answer'),
            _buildFilterOption('Без ответа', 'without_answer'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterOption(String label, String value) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        setState(() => _filter = value);
        _loadQuestions();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: _filter == value
              ? context.colors.brandLight
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: _filter == value
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: _filter == value
                    ? context.colors.brand
                    : context.colors.textPrimary,
              ),
            ),
            if (_filter == value) const Spacer(),
            if (_filter == value)
              Icon(Icons.check, color: context.colors.brand, size: 20),
          ],
        ),
      ),
    );
  }
}

/// 🔥 Shimmer-скелетон карточки отзыва.
class _ReviewCardSkeleton extends StatelessWidget {
  const _ReviewCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(height: 128, width: 96, borderRadius: 12),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(height: 24, width: 100, borderRadius: 4),
                SizedBox(height: 8),
                SkeletonBox(height: 28, width: 200, borderRadius: 6),
                SizedBox(height: 8),
                SkeletonBox(height: 22, width: 120, borderRadius: 4),
                SizedBox(height: 12),
                Row(
                  children: [
                    SkeletonBox(height: 36, width: 36, borderRadius: 18),
                    SizedBox(width: 8),
                    SkeletonBox(height: 36, width: 36, borderRadius: 18),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
