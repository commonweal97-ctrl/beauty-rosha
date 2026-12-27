// lib/screens/profile/reviews_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/screens/profile/reviews/questions_tab.dart';
import 'package:beauty_rosha/screens/profile/reviews/review_card.dart';
import 'package:beauty_rosha/screens/profile/reviews/to_rate_card.dart';
import 'package:beauty_rosha/services/review_service.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:beauty_rosha/widgets/skeletons/skeleton_box.dart';
import 'package:material_ui/material_ui.dart';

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

    final result = await ReviewService.getMyReviews();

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
                            const QuestionsTab(),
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
        itemBuilder: (context, index) =>
            ReviewCard(review: _reviews[index], onEdit: _loadData),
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
        itemBuilder: (context, index) =>
            ToRateCard(item: _toRate[index], onRated: _loadData),
      ),
    );
  }
}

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
