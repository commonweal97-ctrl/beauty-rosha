// lib/widgets/bonus_history_popup.dart
import 'package:flutter/material.dart';

import '../core/app_logger.dart';
import '../services/api_service.dart';
import '../core/app_colors.dart';

// ========================================================================
// BONUS HISTORY POPUP
// ========================================================================

class BonusHistoryPopup extends StatefulWidget {
  const BonusHistoryPopup({super.key});

  @override
  State<BonusHistoryPopup> createState() => _BonusHistoryPopupState();

  // ========================================================================
  // STATIC SHOW METHOD — ПОВЕРХ ВСЕГО (как CityPicker)
  // ========================================================================

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => const BonusHistoryPopup(),
    );
  }
}

class _BonusHistoryPopupState extends State<BonusHistoryPopup> {
  static const _logTag = 'BonusHistoryPopup';

  final List<Map<String, dynamic>> _history = [];
  bool _isLoading = true;
  bool _hasMore = true;
  int _currentPage = 1;
  bool _loadingMore = false;
  int _totalItems = 0;

  List<Map<String, dynamic>> _expiringBatches = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _loadExpiringBatches();
  }

  Future<void> _loadHistory() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);

    final result = await ApiService.get(
      '/api/bonus/history',
      queryParams: {'page': _currentPage, 'limit': 20},
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadHistory failed: ${result.errorOrNull?.message}',
      );
      setState(() {
        _isLoading = false;
        _loadingMore = false;
        _hasMore = false;
      });
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() {
        _isLoading = false;
        _loadingMore = false;
        _hasMore = false;
      });
      return;
    }

    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final total = data['total'] ?? 0;

    setState(() {
      _history.addAll(items);
      _totalItems = total;
      _hasMore = _history.length < total;
      _isLoading = false;
      _loadingMore = false;
      _currentPage++;
    });
  }

  Future<void> _loadExpiringBatches() async {
    final result = await ApiService.get('/api/bonus/expiring');

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadExpiringBatches failed: ${result.errorOrNull?.message}',
      );
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) return;

    setState(() {
      _expiringBatches = (data['batches'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Padding(
            padding: EdgeInsets.only(top: 12),
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'История бонусов',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                if (_totalItems > 0)
                  Text(
                    '$_totalItems ${_pluralize(_totalItems)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: context.colors.textMuted,
                    ),
                  ),
                SizedBox(width: 8),
                SizedBox(width: 36),
              ],
            ),
          ),

          // Секция сгорающих бонусов
          if (_expiringBatches.isNotEmpty) _buildExpiringSection(),

          Divider(height: 1, color: context.colors.border),

          // Content
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildExpiringSection() {
    return Container(
      margin: EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.colors.brandLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.colors.brandLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_fire_department,
                size: 16,
                color: context.colors.brand,
              ),
              SizedBox(width: 4),
              Text(
                'Сгорят скоро',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _expiringBatches.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final batch = _expiringBatches[index];
                return _buildExpiringCard(batch);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpiringCard(Map<String, dynamic> batch) {
    final amount = batch['amount'] ?? 0;
    final daysLeft = batch['days_left'] ?? 0;
    final expiresAt = batch['expires_at'] ?? '';
    final formattedDate = _formatExpiryDate(expiresAt);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$amount бонусов',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textPrimary,
                ),
              ),
              SizedBox(height: 2),
              Text(
                daysLeft <= 1 ? 'Сгорят завтра' : 'Сгорят $formattedDate',
                style: TextStyle(
                  fontSize: 11,
                  color: context.colors.brand,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: context.colors.brand),
      );
    }

    if (_history.isEmpty && _expiringBatches.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.brand.withValues(alpha: 0.06),
              ),
              child: Icon(
                Icons.card_giftcard,
                size: 32,
                color: context.colors.brand,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Пока нет операций',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: context.colors.textPrimary,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Совершайте покупки и получайте бонусы',
              style: TextStyle(fontSize: 13, color: context.colors.textMuted),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: 8),
      itemCount: _history.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= _history.length) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _loadHistory());
          return Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.colors.brand,
                ),
              ),
            ),
          );
        }

        return _buildHistoryItem(_history[index]);
      },
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> item) {
    final amount = item['amount'] ?? 0;
    final isPositive = amount > 0;
    final reason = item['reason'] ?? '';
    final createdAt = item['created_at'] ?? '';
    final orderId = item['order_id'];

    final formattedDate = _formatDate(createdAt);
    final icon = isPositive
        ? Icons.add_circle_outline
        : Icons.remove_circle_outline;
    final iconColor = isPositive
        ? context.colors.success
        : context.colors.brand;
    final amountText = isPositive ? '+$amount' : '$amount';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reason,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 3),
                Text(
                  formattedDate,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amountText,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: iconColor,
                ),
              ),
              if (orderId != null)
                Text(
                  'Заказ #$orderId',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: context.colors.textDisabled,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _pluralize(int n) {
    final m10 = n % 10, m100 = n % 100;
    if (m10 == 1 && m100 != 11) return 'операция';
    if ([2, 3, 4].contains(m10) && ![12, 13, 14].contains(m100)) {
      return 'операции';
    }
    return 'операций';
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr).toLocal();
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inDays == 0) {
        return 'Сегодня, ${_pad(date.hour)}:${_pad(date.minute)}';
      } else if (diff.inDays == 1) {
        return 'Вчера, ${_pad(date.hour)}:${_pad(date.minute)}';
      } else if (diff.inDays < 7) {
        return '${diff.inDays} дн. назад';
      } else {
        return '${_pad(date.day)}.${_pad(date.month)}.${date.year}';
      }
    } catch (_) {
      return dateStr;
    }
  }

  String _formatExpiryDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr).toLocal();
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
    } catch (_) {
      return dateStr;
    }
  }

  String _pad(int n) => n.toString().padLeft(2, '0');
}
