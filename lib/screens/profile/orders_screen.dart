// lib/screens/profile/orders_screen.dart
import 'dart:convert';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/screens/profile/order_detail_screen.dart';
import 'package:beauty_rosha/services/haptic_service.dart';
import 'package:beauty_rosha/services/orders_service.dart';
import 'package:beauty_rosha/services/store_service.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/common/skeleton_box.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Заказы (история).
class OrdersScreen extends StatefulWidget {
  /// Создаёт экран.
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  static const _logTag = 'OrdersScreen';

  List<_GroupedOrders> _groupedOrders = [];
  bool _isLoading = true;

  final ScrollController _scrollController = ScrollController();
  late OrderRefreshProvider _orderRefreshProvider;

  @override
  void initState() {
    super.initState();
    _loadOrders();
    _orderRefreshProvider = context.read<OrderRefreshProvider>();
    _orderRefreshProvider.addListener(_onOrderChanged);
  }

  @override
  void dispose() {
    _orderRefreshProvider.removeListener(_onOrderChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _onOrderChanged() {
    _loadOrders(forceRefresh: true);
  }

  Future<void> _loadOrders({bool forceRefresh = false}) async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      final result = await OrdersService.loadOrders(forceRefresh: forceRefresh);

      if (!mounted) return;

      final grouped = _groupByMonth(result.data);

      setState(() {
        _groupedOrders = grouped;
        _isLoading = false;
      });
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'loadOrders failed', e, st);
      if (!mounted) return;
      setState(() => _isLoading = false);

      if (_groupedOrders.isEmpty) {
        showAppleSnackBar(context, 'Не удалось загрузить заказы');
      }
    }
  }

  String _getStatusText(Map<String, dynamic> order) {
    final status = order['status'] ?? '';
    final delivery = order['delivery_method'] ?? '';

    switch (status) {
      case 'pending':
        return 'Черновик';
      case 'awaiting_payment':
        return 'Ожидает оплаты';
      case 'cancelled':
        return 'Отменён';
      case 'returned':
        return 'Возвращён';
      case 'completed':
        return 'Уже доставили';
      case 'processing':
        return delivery == 'pickup-store'
            ? 'Готовим к самовывозу'
            : 'Собираем ваш заказ';
      case 'shipping':
        return 'Доставляется';
      case 'ready_pickup':
        return delivery == 'pickup-store'
            ? 'Готов к получению'
            : 'Прибыл в пункт выдачи';
      default:
        return 'В обработке';
    }
  }

  Color _getStatusColor(Map<String, dynamic> order) {
    final status = order['status'] ?? '';
    final payment = order['payment_status'] ?? '';

    if (status == 'awaiting_payment') return const Color(0xFF856404);
    if (status == 'cancelled') return const Color(0xFFB0B0B0);
    if (payment == 'paid') return const Color(0xFF155724);
    return const Color(0xFF004085);
  }

  String _getDeliveryText(Map<String, dynamic> order) {
    final method = order['delivery_method'] ?? '';
    switch (method) {
      case 'pickup-store':
        return 'Самовывоз: ${StoreService.getDefaultAddress()}';
      case 'courier':
        return 'Курьерская доставка';
      case 'pickup-point':
        final deliveryData = asString(order['delivery_data']);
        var data = <String, dynamic>{};
        if (deliveryData is String) {
          try {
            data = asMap(jsonDecode(asString(deliveryData) ?? '{}')) ?? {};
          } on Exception catch (_) {
            // Не удалось распарсить — оставляем пустым.
          }
        }
        final pointAddress = data['point_address'] ?? '';
        if (pointAddress is String && pointAddress.isNotEmpty) {
          return pointAddress;
        }
        return 'Пункт выдачи';
      default:
        return '';
    }
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      const months = [
        'янв',
        'фев',
        'мар',
        'апр',
        'мая',
        'июн',
        'июл',
        'авг',
        'сен',
        'окт',
        'ноя',
        'дек',
      ];
      return '${date.day} ${months[date.month - 1]}';
    } on Exception catch (_) {
      return dateStr;
    }
  }

  String _formatTime(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } on Exception catch (_) {
      return '';
    }
  }

  List<_GroupedOrders> _groupByMonth(List<Map<String, dynamic>> orders) {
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

    for (final order in orders) {
      final dateStr = asString(order['created_at']) ?? '';
      if (dateStr.isEmpty) continue;
      try {
        final date = DateTime.parse(dateStr);
        final key = '${months[date.month - 1]} ${date.year}';
        grouped.putIfAbsent(key, () => []);
        grouped[key]!.add(order);
      } on Exception catch (_) {}
    }

    final sortedEntries = grouped.entries.toList()
      ..sort((a, b) {
        final aParts = a.key.split(' ');
        final bParts = b.key.split(' ');
        final aYear = int.tryParse(aParts.last) ?? 0;
        final bYear = int.tryParse(bParts.last) ?? 0;
        final aMonth = months.indexOf(aParts.first);
        final bMonth = months.indexOf(bParts.first);

        if (aYear != bYear) return bYear.compareTo(aYear);
        return bMonth.compareTo(aMonth);
      });

    return sortedEntries
        .map((entry) => _GroupedOrders(header: entry.key, orders: entry.value))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Theme.of(context).brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
        statusBarBrightness: Theme.of(context).brightness == Brightness.dark
            ? Brightness.dark
            : Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: Stack(
          children: [
            Positioned.fill(
              child: Column(
                children: [
                  SizedBox(height: topPadding + 48),
                  Expanded(
                    child: _isLoading
                        ? ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                            itemCount: 5,
                            itemBuilder: (_, _) => const _OrderCardSkeleton(),
                          )
                        : RefreshIndicator(
                            color: context.colors.brand,
                            onRefresh: () => _loadOrders(forceRefresh: true),
                            child: _groupedOrders.isEmpty
                                ? ListView(children: [_buildEmptyState()])
                                : ListView.builder(
                                    controller: _scrollController,
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      12,
                                      16,
                                      100,
                                    ),
                                    itemCount: _groupedOrders.length,
                                    itemBuilder: (context, index) =>
                                        _buildMonthGroup(_groupedOrders[index]),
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
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
                child: Container(
                  padding: EdgeInsets.only(top: topPadding, bottom: 4),
                  color: context.colors.surface,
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
                          'Заказы',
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
              ),
            ),
            Positioned(
              bottom: bottomPadding + 20,
              right: 40,
              child: ScrollToTopButton(scrollController: _scrollController),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.7,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📦', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              'У вас пока нет заказов',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Перейдите в каталог, чтобы выбрать товары',
              style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthGroup(_GroupedOrders group) {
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
        ...group.orders.map(_buildOrderCard),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final statusText = _getStatusText(order);
    final statusColor = _getStatusColor(order);
    final deliveryText = _getDeliveryText(order);
    final dateText = _formatDate(asString(order['created_at']) ?? '');
    final timeText = _formatTime(asString(order['created_at']) ?? '');
    // Первая картинка заказа — OrdersService (batch-details, main_image_thumb).
    final image = asString(order['_first_image']);

    final deliveryData = order['delivery_data'];
    var data = <String, dynamic>{};
    if (deliveryData is String) {
      try {
        data = asMap(jsonDecode(deliveryData)) ?? {};
      } on Exception catch (_) {
        // Не удалось распарсить — оставляем пустым.
      }
    } else if (deliveryData is Map) {
      data = Map<String, dynamic>.from(deliveryData);
    }
    final provider = data['provider'] ?? '';
    final providerIcons = {
      'cdek': 'assets/images/CDEKLogo.png',
      'yandex': 'assets/images/YandexLogo.png',
      'fivepost': 'assets/images/5postlogo.png',
      'russian_post': 'assets/images/Pochalogo.png',
      'ozon': 'assets/images/OzonLogo.png',
    };
    final iconPath = providerIcons[provider];

    return GestureDetector(
      onTap: () {
        HapticService.light();
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OrderDetailScreen(orderId: order['id'] as int),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                  if (deliveryText.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (iconPath != null)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Image.asset(iconPath, width: 16, height: 16),
                          ),
                        Expanded(
                          child: Text(
                            deliveryText,
                            style: TextStyle(
                              fontSize: 13,
                              color: context.colors.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '#${order['id']} от $dateText $timeText',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textDisabled,
                    ),
                  ),
                ],
              ),
            ),
            if (image != null) ...[
              const SizedBox(width: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 48,
                  height: 64,
                  decoration: BoxDecoration(
                    border: Border.all(color: context.colors.border),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: image,
                    fit: BoxFit.cover,
                    placeholder: (_, _) =>
                        Container(color: context.colors.surfaceAlt),
                    errorWidget: (_, _, _) =>
                        Container(color: context.colors.surfaceAlt),
                  ),
                ),
              ),
            ],
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: context.colors.border, size: 24),
          ],
        ),
      ),
    );
  }
}

class _GroupedOrders {
  const _GroupedOrders({required this.header, required this.orders});
  final String header;
  final List<Map<String, dynamic>> orders;
}

/// 🔥 Shimmer-скелетон карточки заказа (как у маркетплейсов).
class _OrderCardSkeleton extends StatelessWidget {
  const _OrderCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(height: 20, width: 140, borderRadius: 6),
                SizedBox(height: 8),
                SkeletonBox(height: 14, width: 180, borderRadius: 4),
                SizedBox(height: 6),
                SkeletonBox(height: 12, width: 200, borderRadius: 4),
                SizedBox(height: 6),
                SkeletonBox(height: 12, width: 120, borderRadius: 4),
              ],
            ),
          ),
          SizedBox(width: 10),
          SkeletonBox(height: 64, width: 48),
        ],
      ),
    );
  }
}
