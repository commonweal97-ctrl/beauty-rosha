// lib/screens/profile/offline_purchase_detail_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/screens/profile/offline_purchases/offline_purchase_parsers.dart';
import 'package:beauty_rosha/screens/profile/widgets/offline_purchase_detail_header.dart';
import 'package:beauty_rosha/screens/profile/widgets/offline_purchase_items_card.dart';
import 'package:beauty_rosha/screens/profile/widgets/offline_purchase_shop_card.dart';
import 'package:beauty_rosha/screens/profile/widgets/offline_purchase_total_card.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/store_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Детали офлайн-покупки (чек).
class OfflinePurchaseDetailScreen extends StatefulWidget {
  /// Создаёт экран.
  const OfflinePurchaseDetailScreen({required this.purchaseId, super.key});

  /// ID покупки.
  final int purchaseId;

  @override
  State<OfflinePurchaseDetailScreen> createState() =>
      _OfflinePurchaseDetailScreenState();
}

class _OfflinePurchaseDetailScreenState
    extends State<OfflinePurchaseDetailScreen> {
  static const _logTag = 'OfflinePurchaseDetailScreen';

  Map<String, dynamic>? _purchase;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final result = await ApiService.get(
      '/api/offline-purchases/detail?id=${widget.purchaseId}',
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadDetail(${widget.purchaseId}) failed: '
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

    setState(() {
      _purchase = data;
      _isLoading = false;
    });
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      const months = [
        'января',
        'февраля',
        'марта',
        'апреля',
        'мая',
        'июня',
        'июля',
        'августа',
        'сентября',
        'октября',
        'ноября',
        'декабря',
      ];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } on Exception catch (_) {
      return dateStr;
    }
  }

  Future<void> _callPhone(String phone) async {
    final url = Uri.parse('tel:$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  void _openProduct(String slug) {
    MainShell.push<void>(context, ProductDetailScreen(slug: slug));
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: Stack(
          children: [
            Center(
              child: CircularProgressIndicator(color: context.colors.brand),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: OfflinePurchaseDetailHeader(
                topPadding: topPadding,
                title: 'Чек',
                subtitle: '',
              ),
            ),
          ],
        ),
      );
    }

    if (_purchase == null) {
      return Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: Stack(
          children: [
            Center(
              child: Text(
                'Чек не найден',
                style: TextStyle(color: context.colors.textMuted),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: OfflinePurchaseDetailHeader(
                topPadding: topPadding,
                title: 'Чек',
                subtitle: '',
              ),
            ),
          ],
        ),
      );
    }

    final items = parseOfflinePurchaseItems(_purchase!['items']);
    final total = parseOfflinePurchaseDouble(_purchase!['total']);
    final checkId = asString(_purchase!['check_id']) ?? '';
    final shopName = asString(_purchase!['shop_name']) ?? 'Б•Роща — Брянск';
    final shopAddress =
        asString(_purchase!['shop_address']) ??
        StoreService.getDefaultAddress();
    final date = asString(_purchase!['purchase_date']) ?? '';
    final paymentMethod = asString(_purchase!['payment_method']) ?? 'Не указан';
    final itemCount = items.length;

    return Scaffold(
      backgroundColor: context.colors.surfaceAlt,
      body: Stack(
        children: [
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(height: topPadding + 48),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        OfflinePurchaseShopCard(
                          shopName: shopName,
                          shopAddress: shopAddress,
                          onCallPhone: _callPhone,
                        ),
                        const SizedBox(height: 12),
                        OfflinePurchaseItemsCard(
                          items: items,
                          onProductTap: _openProduct,
                        ),
                        const SizedBox(height: 12),
                        OfflinePurchaseTotalCard(
                          total: total,
                          itemCount: itemCount,
                          paymentMethod: paymentMethod,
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
            child: OfflinePurchaseDetailHeader(
              topPadding: topPadding,
              title: 'Чек $checkId',
              subtitle: _formatDate(date),
            ),
          ),
        ],
      ),
    );
  }
}
