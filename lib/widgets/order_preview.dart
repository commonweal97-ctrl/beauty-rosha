// lib/widgets/order_preview.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/color_utils.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/profile/orders_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/orders_api.dart';
import 'package:beauty_rosha/services/orders_service.dart';
import 'package:beauty_rosha/widgets/order_preview/order_preview_helpers.dart';
import 'package:beauty_rosha/widgets/order_preview/order_preview_images_stack.dart';
import 'package:beauty_rosha/widgets/order_preview/order_preview_skeleton.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Превью заказа (статус, оплата, позиции).
class OrderPreview extends StatefulWidget {
  /// Создаёт превью.
  const OrderPreview({super.key});

  @override
  State<OrderPreview> createState() => OrderPreviewState();
}

/// Состояние превью заказа.
class OrderPreviewState extends State<OrderPreview> {
  static const _logTag = 'OrderPreview';

  Map<String, dynamic>? _lastOrder;
  List<String> _images = [];
  bool _isLoading = true;
  late OrderRefreshProvider _orderRefreshProvider;

  @override
  void initState() {
    super.initState();
    _loadLastOrder();
    _orderRefreshProvider = context.read<OrderRefreshProvider>();
    _orderRefreshProvider.addListener(_onOrderChanged);
  }

  @override
  void dispose() {
    _orderRefreshProvider.removeListener(_onOrderChanged);
    super.dispose();
  }

  void _onOrderChanged() {
    // P1: refresh() инвалидирует кэш /api/orders/ (иначе cache hit -> stale order).
    refresh();
  }

  /// Перезагружает заказ.
  Future<void> refresh() async {
    ApiService.invalidateCache(prefix: '/api/orders/');
    await _loadLastOrder(forceRefresh: true);
  }

  Future<void> _loadLastOrder({bool forceRefresh = false}) async {
    // SSOT: OrdersService.loadOrders (кэш 5 мин + фон refresh)
    final OrdersResult ordersResult;
    try {
      ordersResult = await OrdersService.loadOrders(forceRefresh: forceRefresh);
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'loadLastOrder failed: $e');
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    if (!mounted) return;

    final orders = ordersResult.data;

    if (orders.isEmpty) {
      setState(() {
        _lastOrder = null;
        _images = [];
        _isLoading = false;
      });
      return;
    }

    final order = Map<String, dynamic>.from(orders.first);
    final orderId = order['id'];
    final images = <String>[];

    if (orderId != null) {
      // SSOT: OrdersApi.detail (Result<List<Map>>)
      final detailResult = await OrdersApi.detail(
        orderId is int ? orderId : int.parse(orderId.toString()),
      );

      if (!mounted) return;

      if (detailResult.isSuccess) {
        final detailItems =
            detailResult.valueOrNull ?? const <Map<String, dynamic>>[];

        for (final item in detailItems.take(2)) {
          final img =
              item['main_image_thumb'] ??
              item['main_image_card'] ??
              item['main_image'] ??
              item['image'];
          if (img != null && img.toString().isNotEmpty) {
            images.add(img.toString());
          }
        }
      } else {
        AppLogger.warning(
          _logTag,
          'detail($orderId) failed: ${detailResult.errorOrNull?.message}',
        );
      }
    }

    if (!mounted) return;

    setState(() {
      _lastOrder = order;
      _images = images;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _buildContent();
  }

  Widget _buildContent() {
    if (_isLoading) return const OrderPreviewSkeleton();
    if (_lastOrder == null) return const SizedBox.shrink();

    final order = _lastOrder!;
    final statusText = asString(order['status_text']) ?? '';
    final fallbackColor = Theme.of(context).brightness == Brightness.dark
        ? AppColors.dark.infoText
        : const Color(0xFF004085);
    final statusColor = readableOnSurface(
      context,
      hexToColor(asString(order['status_color']), fallback: fallbackColor),
    );
    final deliveryLabel = asString(order['delivery_label']) ?? '';
    final deliverySubtitle = asString(order['delivery_subtitle']) ?? '';
    final dateText = formatOrderPreviewDate(
      asString(order['created_at']) ?? '',
    );
    final timeText = formatOrderPreviewTime(
      asString(order['created_at']) ?? '',
    );
    final data = parseOrderPreviewDeliveryData(order);
    final provider = (data['provider'] ?? '').toString().toUpperCase();

    return GestureDetector(
      onTap: () => MainShell.push<void>(context, const OrdersScreen()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Заказы',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                        if (deliveryLabel.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              if (provider.isNotEmpty)
                                orderPreviewProviderIcon(provider),
                              Flexible(
                                child: Text(
                                  deliveryLabel,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: context.colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (deliverySubtitle.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            deliverySubtitle,
                            style: TextStyle(
                              fontSize: 14,
                              color: context.colors.textMuted,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          '#${order['id']} от $dateText $timeText',
                          style: TextStyle(
                            fontSize: 14,
                            color: context.colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_images.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    OrderPreviewImagesStack(images: _images),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () =>
                      MainShell.push<void>(context, const OrdersScreen()),
                  child: Text(
                    'Все заказы →',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.colors.brand,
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
}
