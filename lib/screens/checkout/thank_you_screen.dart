// lib/screens/checkout/thank_you_screen.dart
import 'dart:async';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/screens/checkout/widgets/thank_you/thank_you_card.dart';
import 'package:beauty_rosha/screens/checkout/widgets/thank_you/thank_you_product_grid.dart';
import 'package:beauty_rosha/screens/checkout/widgets/thank_you/thank_you_section_header.dart';
import 'package:beauty_rosha/screens/checkout/widgets/thank_you/thank_you_skeleton.dart';
import 'package:beauty_rosha/services/analytics_service.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/crashlytics_service.dart';
import 'package:beauty_rosha/services/log_service.dart';
import 'package:beauty_rosha/services/orders_api.dart';
import 'package:beauty_rosha/services/payment_verifier.dart';
import 'package:beauty_rosha/services/recommendation_service.dart';
import 'package:beauty_rosha/widgets/app_header.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Экран «Спасибо за заказ» (после оплаты).
class ThankYouScreen extends StatefulWidget {
  /// Создаёт экран.
  const ThankYouScreen({required this.orderId, super.key});

  /// ID оплаченного заказа.
  final int orderId;

  @override
  State<ThankYouScreen> createState() => _ThankYouScreenState();
}

class _ThankYouScreenState extends State<ThankYouScreen> {
  static const _logTag = 'ThankYouScreen';

  Map<String, dynamic>? _order;
  List<String> _orderImages = [];
  List<Product> _upsells = [];
  List<Product> _recommendations = [];
  bool _loading = true;
  bool _upsellsLoading = false;
  bool _recsLoading = false;
  bool _upsellsEnded = false;
  int _upsellsPage = 1;
  int _recsPage = 1;
  bool _hasMoreUpsells = true;
  bool _hasMoreRecommendations = true;
  bool _loadingMore = false;
  bool _showContent = false;
  final ScrollController _scrollController = ScrollController();
  double _lastOffset = 0;
  Timer? _statusTimer;

  @override
  void initState() {
    super.initState();

    CrashlyticsService.log('ThankYouScreen shown: order ${widget.orderId}');

    _loadOrderData();
    _startStatusPolling();
    _scrollController.addListener(() {
      final newOffset = _scrollController.offset;
      if ((newOffset - _lastOffset).abs() > 0.5) {
        _lastOffset = newOffset;
        setState(() {});
      }
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 400) {
        _loadMore();
      }
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _startStatusPolling() {
    _statusTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (_order != null && _order!['payment_status'] != 'paid') {
        await _refreshOrderStatus();
      } else {
        _statusTimer?.cancel();
      }
    });
  }

  Future<void> _refreshOrderStatus() async {
    // Шаг 1: активная проверка оплаты в Модульбанке
    // (если вебхук не пришёл — узнаём оплату из выписки банка)
    try {
      final checkRes = await ApiService.get(
        '/api/payment/check-status?order_id=${widget.orderId}',
      );
      if (checkRes.isSuccess) {
        final checkData = checkRes.valueOrNull;
        // SSOT: PaymentVerifier.classify
        // (payment_status приоритетнее status, processing → pending).
        final checkStatus = PaymentVerifier.classify(checkData ?? {});
        if (checkStatus == PaymentStatus.paid) {
          AppLogger.info(
            _logTag,
            'checkStatus: order ${widget.orderId} → paid (Modulbank)',
          );
          // Шаг 5c-4: лог оплаты (fire-and-forget)
          unawaited(
            LogService.logAction(
              'order_paid',
              entityType: 'order',
              entityId: widget.orderId,
              payload: {'source': 'polling'},
            ),
          );
        }
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'checkStatus failed: $e');
    }

    // Шаг 2: читаем актуальный статус из БД (SSOT: OrdersApi.detail)
    final result = await OrdersApi.detail(widget.orderId);

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'refreshOrderStatus(${widget.orderId}) failed: '
        '${result.errorOrNull?.message}',
      );
      return;
    }

    final data = result.valueOrNull;
    if (data == null || data.isEmpty) return;

    final newStatus = Map<String, dynamic>.from(data.first);

    if (newStatus['payment_status'] != _order?['payment_status']) {
      // Шаг 5c-4: лог оплаты (если новый статус = paid), fire-and-forget
      if (newStatus['payment_status'] == 'paid') {
        unawaited(
          LogService.logAction(
            'order_paid',
            entityType: 'order',
            entityId: widget.orderId,
            payload: {'source': 'detail-fallback'},
          ),
        );
      }
      await CrashlyticsService.log(
        'Order ${widget.orderId} payment status changed: '
        '${_order?['payment_status']} -> ${newStatus['payment_status']}',
      );

      if (!mounted) return;
      setState(() => _order = newStatus);
    }
  }

  Future<void> _onRefresh() async {
    _upsellsPage = 1;
    _hasMoreUpsells = true;
    _upsellsEnded = false;
    _upsells = [];
    _recsPage = 1;
    _hasMoreRecommendations = true;
    _recommendations = [];
    await _loadOrderData();
  }

  List<String> _extractProductIds(List<dynamic> items) {
    return items
        .map((i) => (i is Map ? i['product_id']?.toString() : null) ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
  }

  void _extractImages(List<dynamic> items) {
    _orderImages = items
        .map((item) {
          if (item is! Map) return null;
          final img = item['main_image']?.toString() ?? '';
          if (img.isEmpty) return null;
          return img.startsWith('http') ? img : '${ApiConfig.baseUrl}/$img';
        })
        .whereType<String>()
        .toSet()
        .toList();
  }

  Future<void> _loadOrderData() async {
    // SSOT: OrdersApi.detail (Result<List<Map>>)
    final result = await OrdersApi.detail(widget.orderId);

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadOrderData(${widget.orderId}) failed: '
        '${result.errorOrNull?.message}',
      );
    } else {
      final data = result.valueOrNull;
      if (data != null && data.isNotEmpty) {
        final first = data.first;
        {
          _order = Map<String, dynamic>.from(first);
          _extractImages(data);

          final totalRaw = _order?['total'];
          final double total;
          if (totalRaw is num) {
            total = totalRaw.toDouble();
          } else if (totalRaw is String) {
            total = double.tryParse(totalRaw) ?? 0;
          } else {
            total = 0;
          }

          await CrashlyticsService.log(
            'Order ${widget.orderId} loaded: total $total, '
            'payment ${_order?['payment_status']}',
          );

          unawaited(
            AnalyticsService.logPurchase(widget.orderId.toString(), total),
          );

          final productIds = _extractProductIds(data);
          if (productIds.isNotEmpty) {
            await _loadUpsells(productIds);
          } else {
            _upsellsEnded = true;
            await _loadRecommendations();
          }
        }
      }
    }

    if (!mounted) return;
    setState(() => _loading = false);

    Future<void>.delayed(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _showContent = true);
    });
  }

  Future<void> _loadUpsells(List<String> productIds) async {
    setState(() => _upsellsLoading = true);

    await CrashlyticsService.log(
      'Loading upsells for order ${widget.orderId}: '
      '${productIds.length} products',
    );

    final products = await _loadProducts(
      '/api/products/upsells'
      '?product_ids=${productIds.join(',')}&limit=12&page=1',
    );

    if (products.isEmpty) {
      _upsellsEnded = true;
      _hasMoreUpsells = false;
      await _loadRecommendations();
    }

    if (!mounted) return;
    setState(() {
      _upsells = products;
      _upsellsLoading = false;
    });
  }

  Future<void> _loadRecommendations() async {
    if (_recsLoading) return;
    setState(() => _recsLoading = true);
    _recsPage = 1;

    await CrashlyticsService.log(
      'Loading recommendations for order ${widget.orderId}',
    );

    final products = await _loadRecommendationsPage(1);

    if (!mounted) return;
    setState(() {
      _recommendations = products;
      _recsLoading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);

    try {
      if (!_upsellsEnded && _hasMoreUpsells) {
        _upsellsPage++;
        final items = _order?['items'];
        final itemsList = items is List ? items : const <dynamic>[];
        final productIds = _extractProductIds(itemsList);

        final products = await _loadProducts(
          '/api/products/upsells'
          '?product_ids=${productIds.join(',')}&limit=12&page=$_upsellsPage',
        );

        if (products.isEmpty || products.length < 12) {
          _upsellsEnded = true;
          _hasMoreUpsells = false;
          await _loadRecommendations();
        } else if (mounted) {
          setState(() => _upsells.addAll(products));
        }
      } else if (_hasMoreRecommendations) {
        _recsPage++;
        final products = await _loadRecommendationsPage(_recsPage);

        if (products.isEmpty) {
          _hasMoreRecommendations = false;
        } else if (mounted) {
          setState(() => _recommendations.addAll(products));
        }
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'loadMore failed', e);
    }

    if (mounted) setState(() => _loadingMore = false);
  }

  /// Загрузить страницу рекомендаций (RecommendationService).
  Future<List<Product>> _loadRecommendationsPage(int page) async {
    final result = await RecommendationService.getUserRecommendations(
      page: page,
      limit: 12,
    );
    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadRecommendationsPage($page) failed: ${result.errorOrNull?.message}',
      );
      return [];
    }
    final data = result.valueOrNull?['data'];
    var productsRaw = const <dynamic>[];
    if (data is Map && data['products'] is List) {
      productsRaw = data['products'] as List;
    } else if (data is List) {
      productsRaw = data;
    }
    return productsRaw
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  }

  Future<List<Product>> _loadProducts(String url) async {
    final result = await ApiService.get(url);

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadProducts("$url") failed: ${result.errorOrNull?.message}',
      );
      return [];
    }

    final data = result.valueOrNull?['data'];

    var productsRaw = const <dynamic>[];
    if (data is Map && data['products'] is List) {
      productsRaw = data['products'] as List;
    } else if (data is List) {
      productsRaw = data;
    }

    return productsRaw
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final scrollOffset = _scrollController.hasClients
        ? _scrollController.offset.clamp(0.0, 100.0)
        : 0.0;
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final totalHeaderHeight = statusBarHeight + 56.0 + 30;

    if (_loading) {
      return Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: const Stack(
          children: [
            SafeArea(child: ThankYouSkeleton()),
            Positioned(top: 0, left: 0, right: 0, child: AppHeader()),
          ],
        ),
      );
    }

    final paymentMethod = _order?['payment_method'] ?? '';
    final paymentStatus = _order?['payment_status'] ?? '';

    final isReallyPaid = paymentStatus == 'paid';
    final isPodeli = paymentMethod == 'podeli';

    String titleText;
    String subtitleText;
    Color iconBgColor;
    Color iconColor;
    IconData iconData;

    if (isReallyPaid) {
      titleText = 'Успешно оплачен';
      subtitleText = 'Ваш заказ успешно оплачен и уже обрабатывается';
      iconBgColor = context.colors.successBg;
      iconColor = context.colors.successText;
      iconData = Icons.check;
    } else if (isPodeli) {
      titleText = 'Ожидание оплаты';
      subtitleText =
          'Подтверждаем оплату через Подели. '
          'Это займёт несколько секунд.';
      iconBgColor = context.colors.warningBg;
      iconColor = context.colors.warningText;
      iconData = Icons.hourglass_top;
    } else if (paymentMethod == 'card') {
      titleText = 'Ожидание оплаты';
      subtitleText = 'Подтверждаем оплату картой. Это займёт несколько секунд.';
      iconBgColor = context.colors.warningBg;
      iconColor = context.colors.warningText;
      iconData = Icons.hourglass_top;
    } else {
      titleText = 'Заказ принят';
      subtitleText = 'Ожидайте подтверждения, оплата при получении';
      iconBgColor = context.colors.infoBg;
      iconColor = context.colors.infoText;
      iconData = Icons.receipt_long;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFFc1163d),
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(top: totalHeaderHeight),
              child: RefreshIndicator(
                color: context.colors.brand,
                onRefresh: _onRefresh,
                child: ListView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 40, bottom: 120),
                  children: [
                    ThankYouCard(
                      titleText: titleText,
                      subtitleText: subtitleText,
                      iconBgColor: iconBgColor,
                      iconColor: iconColor,
                      iconData: iconData,
                      showContent: _showContent,
                      orderImages: _orderImages,
                    ),
                    if (_upsellsLoading && _upsells.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: context.colors.brand,
                          ),
                        ),
                      ),
                    if (_upsells.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      const ThankYouSectionHeader(
                        title: 'С этим товаром покупают',
                      ),
                      ThankYouProductGrid(products: _upsells),
                    ],
                    if (_recsLoading && _recommendations.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: context.colors.brand,
                          ),
                        ),
                      ),
                    if (_recommendations.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      const ThankYouSectionHeader(
                        title: 'Также будут интересны',
                      ),
                      ThankYouProductGrid(products: _recommendations),
                    ],
                    if (_loadingMore)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: context.colors.brand,
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AppHeader(scrollOffset: scrollOffset),
            ),
          ],
        ),
      ),
    );
  }
}
