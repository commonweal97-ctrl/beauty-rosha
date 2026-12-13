// lib/screens/profile/order_detail_screen.dart
import 'dart:async';
import 'dart:convert';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/screens/checkout/payment_webview_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/screens/profile/support_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/live_activity_bridge.dart';
import 'package:beauty_rosha/services/orders_api.dart';
import 'package:beauty_rosha/services/store_service.dart';
import 'package:beauty_rosha/widgets/checkout/cancel_order_dialog.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/common/support_icon_with_badge.dart';
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:beauty_rosha/widgets/order/delivery_progress_bar.dart';
import 'package:beauty_rosha/widgets/rate_product_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Детали заказа (статус, оплата, позиции).
class OrderDetailScreen extends StatefulWidget {
  /// Создаёт экран.
  const OrderDetailScreen({required this.orderId, super.key});

  /// ID заказа.
  final int orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  static const _logTag = 'OrderDetailScreen';

  Map<String, dynamic>? _order;
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;
  bool _isCancelling = false;
  bool _trackingLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final result = await ApiService.get(
      '/api/orders/detail?order_id=${widget.orderId}',
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadDetail(${widget.orderId}) failed: '
        '${result.errorOrNull?.message}',
      );
      setState(() => _isLoading = false);
      return;
    }

    final data = asList<Map<String, dynamic>>(result.valueOrNull?['data']);
    if (data == null || data.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    final first = data.first;
    if (first.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    final order = Map<String, dynamic>.from(first);
    final items = data.whereType<Map<String, dynamic>>().toList();

    setState(() {
      _order = order;
      _items = items;
      _isLoading = false;
    });
    unawaited(_syncLiveActivity(order));
  }

  Future<void> _syncLiveActivity(Map<String, dynamic> order) async {
    final orderId = _parseInt(order['id']);
    if (orderId <= 0) return;

    // Вся логика (eligibility, stage, subtitle, progress) — на бэке.
    // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
    // ignore: lines_longer_than_80_chars
    // Flutter — тонкий клиент: читает order['live_activity'] и передаёт в Swift.
    final la = order['live_activity'];
    if (la is! Map || la['eligible'] != true) {
      await LiveActivityBridge.stopOrderActivity(orderId);
      return;
    }

    await ApiService.loadCookies();
    final authHeaders = <String, String>{
      'User-Agent': 'BeautyRosha/1.0 (Flutter; Dart)',
    };
    final cookieStr = ApiService.cookies;
    if (cookieStr != null && cookieStr.isNotEmpty) {
      authHeaders['Cookie'] = cookieStr;
      for (final part in cookieStr.split('; ')) {
        if (part.startsWith('csrf_token=')) {
          authHeaders['X-CSRF-Token'] = part.replaceFirst('csrf_token=', '');
          break;
        }
      }
    }

    await LiveActivityBridge.syncOrderActivity({
      'order_id': orderId,
      'order_number': (la['order_number'] ?? orderId).toString(),
      'stage_code': (la['stage_code'] ?? 'shipping').toString(),
      'title': (la['title'] ?? 'Курьер в пути').toString(),
      'subtitle': (la['subtitle'] ?? '').toString(),
      'address': (la['address'] ?? '').toString(),
      'progress': (la['progress'] as num?)?.toDouble() ?? 0.75,
      'delivery_type': (la['delivery_type'] ?? 'courier').toString(),
      'provider': (la['provider'] ?? 'local').toString(),
      'headers': authHeaders,
    });
  }

  double _parseDouble(Object? value) {
    if (value == null) return 0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0;
  }

  int _parseInt(Object? value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is double) return value.toInt();
    return 0;
  }

  /// RichText с правильным шрифтом для символа валюты (NBRB для BYN).
  Widget _priceText(
    double price, {
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    String prefix = '',
    TextDecoration? decoration,
  }) {
    final currency = context.read<CurrencyProvider>();
    final isByn = currency.currency == 'BYN';
    // Конвертация RUB → BYN/KZT (orders.total всегда в RUB)
    final rate = currency.rate == 0 ? 1.0 : currency.rate;
    final converted = (isByn || currency.currency == 'KZT')
        ? price / rate
        : price;
    final priceStr = (isByn || currency.currency == 'KZT')
        ? converted.toStringAsFixed(2)
        : (converted == converted.roundToDouble()
              ? converted.toInt().toString()
              : converted.toStringAsFixed(2));
    final symbolFontSize = isByn ? fontSize * 1.15 : fontSize;

    return Text.rich(
      TextSpan(
        children: [
          if (prefix.isNotEmpty)
            TextSpan(
              text: prefix,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: fontWeight,
                color: color,
                decoration: decoration,
              ),
            ),
          TextSpan(
            text: priceStr,
            style: TextStyle(
              fontFamily: isByn ? 'NBRB' : null,
              fontSize: fontSize,
              fontWeight: fontWeight,
              color: color,
              decoration: decoration,
            ),
          ),
          TextSpan(
            text: ' ${currency.symbol}',
            style: TextStyle(
              fontFamily: isByn ? 'NBRB' : null,
              fontSize: symbolFontSize,
              fontWeight: fontWeight,
              color: color,
              decoration: decoration,
            ),
          ),
        ],
      ),
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
      ),
    );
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
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } on Object catch (_) {
      return dateStr;
    }
  }

  String _getPaymentMethodText(String method) {
    switch (method) {
      case 'card':
        return 'Картой онлайн';
      case 'cod':
      case 'offline':
        return 'При получении';
      case 'podeli':
        return 'Подели';
      case 'yandex_split':
        return 'Сплит';
      case 'invoice':
        return 'По счёту';
      default:
        return method.isNotEmpty ? method : 'Не указан';
    }
  }

  Future<void> _callPhone(String phone) async {
    final url = Uri.parse('tel:$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  Future<void> _cancelOrder() async {
    if (_isCancelling) return;
    setState(() => _isCancelling = true);

    try {
      // 1. Preview
      final preview = await OrdersApi.cancelPreview(widget.orderId);
      if (!mounted) return;

      if (preview.isFailure) {
        _showSnack(
          preview.errorOrNull?.userMessage ?? 'Не удалось получить данные',
          warn: true,
          accent: const Color(0xFFDD1847),
        );
        return;
      }

      final info = preview.valueOrNull!;
      if (!info.canCancel) {
        _showSnack(
          info.reason ?? 'Нельзя отменить этот заказ',
          warn: true,
          accent: const Color(0xFFDD1847),
        );
        return;
      }

      // 2. Диалог
      final confirmed = await CancelOrderDialog.show(
        context,
        widget.orderId,
        info,
      );
      if (confirmed != true || !mounted) return;

      // 3. Отмена
      final cancelResult = await OrdersApi.cancel(widget.orderId);
      if (!mounted) return;

      if (cancelResult.isSuccess) {
        _showSnack('Заказ отменён', accent: const Color(0xFF34C759));
        await _loadDetail(); // обновить статус
      } else {
        _showSnack(
          cancelResult.errorOrNull?.userMessage ?? 'Не удалось отменить',
          warn: true,
          accent: const Color(0xFFDD1847),
        );
      }
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  void _showSnack(String msg, {Color? accent, bool warn = false}) {
    if (!mounted) return;
    showAppleSnackBar(context, msg, warn: warn, accent: accent);
  }

  Future<void> _openPayment() async {
    final order = _order;
    if (order == null) return;

    final orderId = widget.orderId;
    final total = _parseDouble(order['total']);
    final deliveryMethod = asString(order['delivery_method']) ?? '';
    final deliveryCost = _parseDouble(order['delivery_cost']);
    final orderStatus = asString(order['status']) ?? '';
    final currency = context.read<CurrencyProvider>().currency;

    if (currency != 'RUB') {
      if (!mounted) return;
      showAppleSnackBar(
        context,
        'Счёт будет направлен на вашу почту',
        type: SnackType.success,
      );
      return;
    }

    final isAwaitingPayment = orderStatus == 'awaiting_payment';

    unawaited(
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: context.colors.surface,
        useRootNavigator: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => SafeArea(
          child: Padding(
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
                const Text(
                  'Выберите способ оплаты',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 20),
                _buildPaymentOption(
                  iconPath: 'assets/payment/card-credit-finance.svg',
                  title: 'Картой онлайн',
                  subtitle: 'Банковской картой',
                  onTap: () {
                    Navigator.pop(ctx);
                    _startPayment(orderId, total, 'card');
                  },
                ),
                if (isAwaitingPayment &&
                    deliveryCost == 0 &&
                    (deliveryMethod == 'pickup-store' ||
                        deliveryMethod == 'courier'))
                  _buildPaymentOption(
                    iconPath: 'assets/payment/hand-money-cash-hold-coins.svg',
                    title: 'При получении',
                    subtitle: 'Оплата при получении заказа',
                    onTap: () {
                      Navigator.pop(ctx);
                      ApiService.post('/api/admin/orders/update-detail', {
                        'order_id': orderId,
                        'payment_method': 'cod',
                      }).then((result) {
                        if (result.isFailure) {
                          AppLogger.warning(
                            _logTag,
                            'update-detail (cod) failed: '
                            '${result.errorOrNull?.message}',
                          );
                        }
                      });
                      _loadDetail();
                    },
                  ),
                if (total <= 30000)
                  _buildPaymentOption(
                    iconPath: 'assets/payment/logo_podeli.png',
                    title: 'Подели',
                    subtitle: 'Оплата частями без переплат',
                    onTap: () {
                      Navigator.pop(ctx);
                      _startPayment(orderId, total, 'podeli');
                    },
                  ),
                const SizedBox(height: 12),
                if (total <= 50000)
                  _buildPaymentOption(
                    iconPath: 'assets/payment/ya_split.png',
                    title: 'Сплит',
                    subtitle: 'Оплата частями от Яндекса',
                    onTap: () {
                      Navigator.pop(ctx);
                      _startPayment(orderId, total, 'yandex_split');
                    },
                  ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentOption({
    required String iconPath,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final isPng = iconPath.endsWith('.png');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: context.colors.surfaceAlt),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: context.colors.brandLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: isPng
                    ? Image.asset(
                        iconPath,
                        width: 28,
                        height: 28,
                        fit: BoxFit.contain,
                      )
                    : SvgPicture.asset(
                        iconPath,
                        width: 28,
                        height: 28,
                        // 🔥 В тёмной теме — белая иконка, в светлой — чёрная
                        colorFilter: ColorFilter.mode(
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.white
                              : Colors.black,
                          BlendMode.srcIn,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: context.colors.textDisabled),
          ],
        ),
      ),
    );
  }

  Future<void> _startPayment(int orderId, double total, String method) async {
    final prefs = await SharedPreferences.getInstance();
    var token = prefs.getString('remember_token') ?? '';

    if (token.isEmpty) {
      token =
          ApiService.cookies
              ?.split('; ')
              .firstWhere(
                (c) => c.startsWith('remember_token='),
                orElse: () => '',
              )
              .replaceFirst('remember_token=', '') ??
          '';
    }

    final refreshResult = await ApiService.post('/api/auth/refresh-token', {});

    if (!mounted) return;

    if (refreshResult.isSuccess) {
      final refreshData = refreshResult.valueOrNull;
      final nested = refreshData?['data'];
      final nestedMap = nested is Map<String, dynamic> ? nested : null;
      final newToken =
          refreshData?['remember_token'] as String? ??
          refreshData?['token'] as String? ??
          nestedMap?['remember_token'] as String? ??
          nestedMap?['token'] as String? ??
          '';
      if (newToken.isNotEmpty) {
        token = newToken;
        await prefs.setString('remember_token', token);
      }
    } else {
      AppLogger.warning(
        _logTag,
        'refresh-token failed: ${refreshResult.errorOrNull?.message}',
      );
    }

    if (token.isEmpty) {
      if (!mounted) return;
      showAppleSnackBar(
        context,
        'Ошибка авторизации. Перезайдите в приложение.',
        type: SnackType.error,
      );
      return;
    }

    final String url;
    if (method == 'podeli') {
      url =
          '${ApiConfig.baseUrl}/api/payment/podeli-pay'
          '?order_id=$orderId'
          '&amount=${total.toInt()}'
          '&token=$token';
    } else if (method == 'yandex_split') {
      url =
          '${ApiConfig.baseUrl}/api/payment/yandex-pay'
          '?order_id=$orderId'
          '&amount=${total.toInt()}'
          '&token=$token';
    } else {
      url =
          '${ApiConfig.baseUrl}/api/payment/pay'
          '?order_id=$orderId'
          '&amount=${total.toInt()}'
          '&token=$token';
    }

    if (!mounted) return;

    final paymentResult = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PaymentWebViewScreen(
          paymentUrl: url,
          orderId: orderId,
          authToken: token,
        ),
      ),
    );

    if (!mounted) return;

    context.read<OrderRefreshProvider>().notifyOrderChanged();

    await _loadDetail();

    if (!mounted) return;

    if (paymentResult ?? false) {
      showAppleSnackBar(
        context,
        '✅ Оплата прошла успешно!',
        type: SnackType.success,
      );
    }
  }

  Future<void> _openTracking() async {
    final order = _order;
    if (order == null) return;

    setState(() {
      _trackingLoading = true;
    });

    Object? deliveryData;
    if (order['delivery_data'] != null) {
      if (order['delivery_data'] is String) {
        try {
          deliveryData = jsonDecode(asString(order['delivery_data']) ?? '{}');
        } on FormatException catch (_) {
          // Не удалось распарсить — оставляем пустым.
        }
      } else {
        deliveryData = order['delivery_data'];
      }
    }
    deliveryData ??= {};
    final provider = deliveryData is Map
        ? (deliveryData['provider'] ?? '')
        : '';

    final result = await ApiService.get(
      '/api/orders/track',
      queryParams: {'order_id': '${widget.orderId}'},
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'tracking($provider) failed: ${result.errorOrNull?.message}',
      );
      setState(() => _trackingLoading = false);
      showAppleSnackBar(context, 'Не удалось загрузить данные отслеживания');
      return;
    }

    final response = result.valueOrNull ?? const {};
    final historyRaw = response['history'];
    final history = historyRaw is List
        ? historyRaw.whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];

    final estimatedDate = asString(response['estimated_delivery_date']);
    if (estimatedDate != null && _order != null) {
      _order!['estimated_delivery_date'] = estimatedDate;
    }

    String? url;
    switch (provider) {
      case 'cdek':
        final cdekNumber = asString(response['cdek_number']);
        if (cdekNumber != null) {
          url = 'https://www.cdek.ru/ru/tracking/?order_id=$cdekNumber';
        }
      case 'russian_post':
        final trackingNumber = asString(response['tracking_number']);
        if (trackingNumber != null) {
          url = 'https://www.pochta.ru/tracking#$trackingNumber';
        } else {
          url = order['custom_tracking_url'] as String?;
        }
      case 'ozon':
        final trackingUrl = asString(response['tracking_url']);
        if (trackingUrl != null && trackingUrl.isNotEmpty) {
          url = trackingUrl;
        } else {
          url = order['custom_tracking_url'] as String?;
        }
      case 'fivepost':
        final customUrl = asString(order['custom_tracking_url']) ?? '';
        if (customUrl.isNotEmpty) {
          url = customUrl;
        } else {
          final senderOrderId =
              order['fivepost_sender_order_id']?.toString() ?? '';
          if (senderOrderId.isNotEmpty) {
            url = 'https://fivepost.ru/tracking/$senderOrderId';
          }
        }
      case 'yandex':
        url = order['custom_tracking_url'] as String?;
    }

    setState(() {
      _trackingLoading = false;
    });

    if (!mounted) return;

    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        useRootNavigator: true,
        builder: (ctx) => _buildTrackingSheet(ctx, history, url),
      ),
    );
  }

  Widget _buildTrackingSheet(
    BuildContext sheetContext,
    List<Map<String, dynamic>> history,
    String? url,
  ) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 8, bottom: 4),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.colors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Отслеживание заказа',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.colors.border),
          if (_trackingLoading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            )
          else if (history.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Text(
                'Нет данных для отслеживания',
                style: TextStyle(color: context.colors.textMuted),
              ),
            )
          else
            Flexible(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                shrinkWrap: true,
                children: [
                  if (url != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: _buildGradientButton(
                        text: 'Отследить на сайте',
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF97316), Color(0xFFEA580C)],
                        ),
                        shadowColor: const Color(0xFFF97316),
                        icon: Icons.open_in_new,
                        onTap: () async {
                          final uri = Uri.parse(url);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                      ),
                    ),
                  ...history.asMap().entries.map((entry) {
                    final event = entry.value;
                    final isActive = entry.key == 0;
                    final isLast = entry.key == history.length - 1;
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: 20,
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isActive
                                          ? const Color(0xFFF97316)
                                          : context.colors.border,
                                    ),
                                  ),
                                ),
                                if (!isLast)
                                  Expanded(
                                    child: Container(
                                      width: 2,
                                      color: context.colors.border,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                bottom: isLast ? 0 : 20,
                                top: 2,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    asString(event['title']) ??
                                        asString(event['status']) ??
                                        '',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: isActive
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isActive
                                          ? const Color(0xFFF97316)
                                          : context.colors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                    // ignore: lines_longer_than_80_chars
                                    '${event['date'] ?? ''} · ${event['time'] ?? ''}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isActive
                                          ? const Color(0xFFF97316)
                                          : context.colors.textMuted,
                                    ),
                                  ),
                                  if ((event['city'] ?? '')
                                      .toString()
                                      .isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        event['city']?.toString() ?? '',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.colors.textMuted,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusPill(BuildContext context, String text, bool isPaid) {
    final bg = isPaid ? const Color(0xFFE8F5E9) : const Color(0xFFFFF8E1);
    final fg = isPaid ? const Color(0xFF2E7D32) : const Color(0xFFF57F17);
    final icon = isPaid ? Icons.check_circle_rounded : Icons.schedule_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: fg,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodChip(BuildContext context, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 14,
            color: context.colors.textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: context.colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGradientButton({
    required LinearGradient gradient,
    required Color shadowColor,
    required VoidCallback onTap,
    String? text,
    Widget? child,
    IconData? icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: gradient,
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          splashColor: Colors.white.withValues(alpha: 0.2),
          highlightColor: Colors.white.withValues(alpha: 0.1),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: Colors.white),
                      const SizedBox(width: 8),
                    ],
                    if (child != null)
                      child
                    else if (text != null)
                      Text(
                        text,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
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
              child: _buildHeader(topPadding, 'Заказ', ''),
            ),
          ],
        ),
      );
    }

    if (_order == null) {
      return Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: Stack(
          children: [
            Center(
              child: Text(
                'Заказ не найден',
                style: TextStyle(color: context.colors.textMuted),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _buildHeader(topPadding, 'Заказ', ''),
            ),
          ],
        ),
      );
    }

    final order = _order!;
    final saleDiscount = _parseDouble(order['sale_discount'] ?? 0);
    final loyaltyDiscount = _parseDouble(order['loyalty_discount']);
    final promoDiscount = _parseDouble(order['promo_discount']);
    final firstOrderDiscount = _parseDouble(order['first_order_discount'] ?? 0);
    final bonusDiscount = _parseDouble(order['bonus_discount']);
    final deliveryCost = _parseDouble(order['delivery_cost']);
    final total = _parseDouble(order['total']);
    final subtotal =
        total +
        saleDiscount +
        loyaltyDiscount +
        promoDiscount +
        firstOrderDiscount +
        bonusDiscount -
        deliveryCost;
    final deliveryMethod = asString(order['delivery_method']) ?? '';
    final paymentMethod = asString(order['payment_method']) ?? '';
    final isPaid = asString(order['payment_status']) == 'paid';
    final orderStatus = asString(order['status']) ?? '';
    final canPay =
        !isPaid &&
        ![
          'completed',
          'cancelled',
          'returned',
          'partial_returned',
        ].contains(orderStatus);
    final canCancel = ![
      'completed',
      'cancelled',
      'returned',
      'partial_returned',
    ].contains(orderStatus);
    final itemCount = _items
        .where((item) => asString(item['name']) != null)
        .length;

    Object? deliveryData;
    if (order['delivery_data'] != null) {
      if (order['delivery_data'] is String) {
        try {
          deliveryData = jsonDecode(asString(order['delivery_data']) ?? '{}');
        } on FormatException catch (_) {
          // Не удалось распарсить — оставляем пустым.
        }
      } else {
        deliveryData = order['delivery_data'];
      }
    }
    deliveryData ??= {};

    final provider =
        (deliveryData is Map ? (deliveryData['provider'] ?? '') : '')
            .toString();

    final isExportedToDelivery =
        order['cdek_export_status'] == 'success' ||
        order['yandex_export_status'] == 'success' ||
        order['fivepost_export_status'] == 'success' ||
        order['russianpost_export_status'] == 'success' ||
        order['ozon_export_status'] == 'success';

    final showTracking =
        deliveryMethod == 'pickup-point' &&
        [
          'cdek',
          'yandex',
          'fivepost',
          'russian_post',
          'ozon',
        ].contains(provider) &&
        isExportedToDelivery;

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
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(
                      bottom: (canPay || showTracking)
                          ? 160
                          : (bottomPadding + 160),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        if (deliveryMethod == 'pickup-store') ...[
                          _buildStoreInfo(),
                          const SizedBox(height: 12),
                          DeliveryProgressBar(
                            status: orderStatus,
                            deliveryMethod: deliveryMethod,
                            createdAt: _formatDate(
                              asString(order['created_at']) ?? '',
                            ),
                            completedAt: asString(order['paid_at']),
                          ),
                        ],
                        if (deliveryMethod == 'courier') ...[
                          _buildCourierInfo(
                            deliveryData is Map
                                ? Map<String, dynamic>.from(deliveryData)
                                : {},
                          ),
                          const SizedBox(height: 12),
                          DeliveryProgressBar(
                            status: orderStatus,
                            deliveryMethod: deliveryMethod,
                            createdAt: _formatDate(
                              asString(order['created_at']) ?? '',
                            ),
                            completedAt: asString(order['paid_at']),
                          ),
                        ],
                        if (deliveryMethod == 'pickup-point') ...[
                          _buildPickupInfo(
                            deliveryData is Map
                                ? Map<String, dynamic>.from(deliveryData)
                                : {},
                          ),
                          const SizedBox(height: 12),
                          DeliveryProgressBar(
                            status: orderStatus,
                            deliveryMethod: deliveryMethod,
                            createdAt: _formatDate(
                              asString(order['created_at']) ?? '',
                            ),
                            shippingAt:
                                asString(order['cdek_exported_at']) ??
                                asString(order['yandex_exported_at']) ??
                                asString(order['fivepost_exported_at']) ??
                                asString(order['russianpost_exported_at']),
                            completedAt: asString(order['paid_at']),
                            estimatedDeliveryDate: asString(
                              order['estimated_delivery_date'],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          color: context.colors.surface,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  20,
                                  12,
                                  8,
                                ),
                                child: Text(
                                  'Товары',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: context.colors.textPrimary,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                              // ignore: lines_longer_than_80_chars
                              ..._items.where((item) => item['name'] != null).map((
                                item,
                              ) {
                                final price = _parseDouble(item['price']);
                                final salePrice = item['sale_price'] != null
                                    ? _parseDouble(item['sale_price'])
                                    : null;
                                final cardPrice = item['card_price'] != null
                                    ? _parseDouble(item['card_price'])
                                    : null;

                                double actualPrice;
                                if (salePrice != null && salePrice < price) {
                                  actualPrice = salePrice.roundToDouble();
                                } else if (cardPrice != null &&
                                    cardPrice < price) {
                                  actualPrice = cardPrice.roundToDouble();
                                } else {
                                  actualPrice = price.roundToDouble();
                                }

                                final qty = _parseInt(item['quantity']);
                                final freeQty = _parseInt(
                                  item['free_quantity'],
                                );
                                final isFree = freeQty > 0 || price == 0.0;
                                final imageRaw =
                                    item['main_image_detail'] ??
                                    item['main_image_card'] ??
                                    item['main_image'] ??
                                    '';
                                final image = imageRaw.toString().replaceAll(
                                  'main.webp',
                                  'main_card.webp',
                                );
                                final slug = asString(item['slug']) ?? '';
                                final displayPrice = isFree
                                    ? 0.0
                                    : actualPrice * qty;
                                final stock = _parseInt(item['stock']);
                                final isUnavailable =
                                    !(item['is_active'] == true ||
                                        item['is_active'] == 1 ||
                                        item['is_active'] == null) ||
                                    stock <= 0;

                                return InkWell(
                                  onTap: slug.isNotEmpty
                                      ? () => Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                ProductDetailScreen(slug: slug),
                                          ),
                                        )
                                      : null,
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      14,
                                      12,
                                      14,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        top: BorderSide(
                                          color: context.colors.border,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ImageLoader(
                                          imageUrl: image,
                                          width: 80,
                                          height: 106,
                                          borderRadius: 12,
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      asString(item['name']) ??
                                                          '',
                                                      style: TextStyle(
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: context
                                                            .colors
                                                            .textPrimary,
                                                      ),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  if (isFree)
                                                    Container(
                                                      margin:
                                                          const EdgeInsets.only(
                                                            left: 6,
                                                          ),
                                                      padding:
                                                          // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                          // ignore: lines_longer_than_80_chars
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 8,
                                                            vertical: 3,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: const Color(
                                                          0xFFE8F5E9,
                                                        ),
                                                        borderRadius:
                                                            // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                            // ignore: lines_longer_than_80_chars
                                                            BorderRadius.circular(
                                                              6,
                                                            ),
                                                      ),
                                                      child: const Text(
                                                        'Бесплатно',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: Color(
                                                            0xFF2E7D32,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.baseline,
                                                textBaseline:
                                                    TextBaseline.alphabetic,
                                                children: [
                                                  if (isFree)
                                                    const Text(
                                                      'Бесплатно',
                                                      style: TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Color(
                                                          0xFF2E7D32,
                                                        ),
                                                      ),
                                                    )
                                                  else
                                                    _priceText(
                                                      displayPrice,
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: const Color(
                                                        0xFFDD1847,
                                                      ),
                                                    ),
                                                  if (!isFree &&
                                                      actualPrice < price) ...[
                                                    const SizedBox(width: 8),
                                                    _priceText(
                                                      price * qty,
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: const Color(
                                                        0xFF999999,
                                                      ),
                                                      decoration: TextDecoration
                                                          .lineThrough,
                                                    ),
                                                    const Text(
                                                      '',
                                                      style: TextStyle(
                                                        fontSize: 0,
                                                        color: Color(
                                                          0xFF999999,
                                                        ),
                                                        decoration:
                                                            TextDecoration
                                                                .lineThrough,
                                                        decorationColor: Color(
                                                          0xFF999999,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                  const SizedBox(width: 12),
                                                  Text(
                                                    '$qty шт.',
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      color: context
                                                          .colors
                                                          .textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                children: [
                                                  if (orderStatus ==
                                                      'completed')
                                                    if (item['is_reviewed'] ==
                                                        true)
                                                      Container(
                                                        padding:
                                                            // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                            // ignore: lines_longer_than_80_chars
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 14,
                                                              vertical: 8,
                                                            ),
                                                        // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                        // ignore: lines_longer_than_80_chars
                                                        decoration: BoxDecoration(
                                                          color: const Color(
                                                            0xFFF0F0F5,
                                                          ),
                                                          borderRadius:
                                                              // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                              // ignore: lines_longer_than_80_chars
                                                              BorderRadius.circular(
                                                                10,
                                                              ),
                                                        ),
                                                        child: const Text(
                                                          'Оценено',
                                                          style: TextStyle(
                                                            fontSize: 13,
                                                            color: Color(
                                                              0xFF999999,
                                                            ),
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                        ),
                                                      )
                                                    else
                                                      GestureDetector(
                                                        onTap: () =>
                                                            // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                            // ignore: lines_longer_than_80_chars
                                                            RateProductSheet.show(
                                                              context,
                                                              item,
                                                              _loadDetail,
                                                            ),
                                                        child: Container(
                                                          padding:
                                                              // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                              // ignore: lines_longer_than_80_chars
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 14,
                                                                vertical: 8,
                                                              ),
                                                          // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                          // ignore: lines_longer_than_80_chars
                                                          decoration: BoxDecoration(
                                                            color: const Color(
                                                              0xFFFDF2F5,
                                                            ),
                                                            borderRadius:
                                                                // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                                // ignore: lines_longer_than_80_chars
                                                                BorderRadius.circular(
                                                                  10,
                                                                ),
                                                          ),
                                                          child: const Text(
                                                            '★ Оценить',
                                                            style: TextStyle(
                                                              fontSize: 13,
                                                              color: Color(
                                                                0xFFDD1847,
                                                              ),
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                  const SizedBox(width: 10),
                                                  GestureDetector(
                                                    onTap: isUnavailable
                                                        ? null
                                                        : () {
                                                            final cart = context
                                                                .read<
                                                                  CartProvider
                                                                >();
                                                            // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                            // ignore: lines_longer_than_80_chars
                                                            final currentInCart =
                                                                // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                                // ignore: lines_longer_than_80_chars
                                                                cart.getQuantity(
                                                                  // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                                  // ignore: lines_longer_than_80_chars
                                                                  item['product_id']
                                                                      as int,
                                                                );
                                                            final maxCanAdd =
                                                                stock -
                                                                currentInCart;
                                                            if (maxCanAdd <=
                                                                0) {
                                                              showAppleSnackBar(
                                                                context,
                                                                // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                                // ignore: lines_longer_than_80_chars
                                                                'Больше нельзя добавить',
                                                                type: SnackType
                                                                    .error,
                                                              );
                                                              return;
                                                            }
                                                            cart.addItemFull({
                                                              'product_id':
                                                                  // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                                  // ignore: lines_longer_than_80_chars
                                                                  item['product_id'],
                                                              'quantity': 1,
                                                              'name':
                                                                  // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                                  // ignore: lines_longer_than_80_chars
                                                                  item['name'] ??
                                                                  '',
                                                              'slug': slug,
                                                              'price':
                                                                  actualPrice,
                                                              'sale_price':
                                                                  // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                                  // ignore: lines_longer_than_80_chars
                                                                  item['sale_price'],
                                                              'card_price':
                                                                  // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                                  // ignore: lines_longer_than_80_chars
                                                                  item['card_price'],
                                                              'main_image':
                                                                  image,
                                                              'stock': stock,
                                                              'brand':
                                                                  // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                                  // ignore: lines_longer_than_80_chars
                                                                  item['brand'] ??
                                                                  '',
                                                              'category_id':
                                                                  null,
                                                              'unavailable':
                                                                  false,
                                                            }, 1);
                                                            showAppleSnackBar(
                                                              context,
                                                              // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                              // ignore: lines_longer_than_80_chars
                                                              'Добавлено в корзину',
                                                              type: SnackType
                                                                  .error,
                                                            );
                                                          },
                                                    child: Container(
                                                      padding:
                                                          // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                          // ignore: lines_longer_than_80_chars
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 14,
                                                            vertical: 8,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: isUnavailable
                                                            ? const Color(
                                                                0xFFE0E0E0,
                                                              )
                                                            : const Color(
                                                                0xFFDD1847,
                                                              ),
                                                        borderRadius:
                                                            // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                                                            // ignore: lines_longer_than_80_chars
                                                            BorderRadius.circular(
                                                              10,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        'В корзину',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          color: isUnavailable
                                                              ? const Color(
                                                                  0xFF999999,
                                                                )
                                                              : Colors.white,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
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
                              }),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          color: context.colors.surface,
                          padding: const EdgeInsets.fromLTRB(12, 20, 12, 24),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '$itemCount ${_pluralItems(itemCount)}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                  _priceText(subtotal),
                                ],
                              ),
                              if (saleDiscount > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Скидка по акции',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: context.colors.success,
                                      ),
                                    ),
                                    _priceText(
                                      saleDiscount,
                                      color: context.colors.success,
                                      prefix: '−',
                                    ),
                                  ],
                                ),
                              ],
                              if (promoDiscount > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Промо-акция',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: context.colors.success,
                                      ),
                                    ),
                                    _priceText(
                                      promoDiscount,
                                      color: context.colors.success,
                                      prefix: '−',
                                    ),
                                  ],
                                ),
                              ],
                              if (loyaltyDiscount > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Скидка по Б-карте',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: context.colors.success,
                                      ),
                                    ),
                                    _priceText(
                                      loyaltyDiscount,
                                      color: context.colors.success,
                                      prefix: '−',
                                    ),
                                  ],
                                ),
                              ],
                              if (firstOrderDiscount > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Иные скидки',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: context.colors.success,
                                      ),
                                    ),
                                    _priceText(
                                      firstOrderDiscount,
                                      color: context.colors.success,
                                      prefix: '−',
                                    ),
                                  ],
                                ),
                              ],
                              if (bonusDiscount > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Списано бонусов',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: context.colors.success,
                                      ),
                                    ),
                                    _priceText(
                                      bonusDiscount,
                                      color: context.colors.success,
                                      prefix: '−',
                                    ),
                                  ],
                                ),
                              ],
                              if (deliveryCost > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Доставка',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                    _priceText(
                                      deliveryCost,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 8),
                              const Divider(),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Итого',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  _priceText(
                                    total,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.brand,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  _buildStatusPill(
                                    context,
                                    isPaid ? 'Оплачен' : 'Не оплачен',
                                    isPaid,
                                  ),
                                  const SizedBox(width: 10),
                                  _buildPaymentMethodChip(
                                    context,
                                    _getPaymentMethodText(paymentMethod),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (canCancel) ...[
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: SizedBox(
                              width: double.infinity,
                              child: TextButton(
                                onPressed: _isCancelling ? null : _cancelOrder,
                                child: _isCancelling
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: context.colors.textMuted,
                                        ),
                                      )
                                    : Text(
                                        'Отменить заказ',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: context.colors.textMuted,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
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
            child: _buildHeader(
              topPadding,
              'Заказ №${widget.orderId}',
              _formatDate(asString(order['created_at']) ?? ''),
            ),
          ),
          if (canPay || showTracking)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  bottomPadding > 0 ? bottomPadding + 8 : 16,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surfaceAlt,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canPay)
                      if (paymentMethod == 'invoice')
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF9E6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 18,
                                color: Color(0xFF856404),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Ожидайте, с вами свяжутся для оплаты',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF856404),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        _buildGradientButton(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Оплатить ',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              _priceText(
                                total,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ],
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              context.colors.brand,
                              context.colors.brandDark,
                            ],
                          ),
                          shadowColor: context.colors.brand,
                          onTap: _openPayment,
                        ),
                    if (canPay && showTracking) const SizedBox(height: 8),
                    if (showTracking)
                      _buildGradientButton(
                        text: 'Отследить',
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF97316), Color(0xFFEA580C)],
                        ),
                        shadowColor: const Color(0xFFF97316),
                        onTap: _openTracking,
                        icon: Icons.search,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(double topPadding, String title, String subtitle) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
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
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () =>
                    MainShell.push<void>(context, const SupportScreen()),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: SupportIconWithBadge(
                      color: context.colors.textPrimary,
                      padding: 0,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStoreInfo() {
    return Container(
      width: double.infinity,
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Самовывоз из магазина',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Б•Роща — Брянск',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            StoreService.getDefaultAddress(),
            style: TextStyle(fontSize: 14, color: context.colors.textMuted),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.colors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const _InfoRow(
                  label: 'График',
                  value: 'Будни: 10:00–19:00\nВыходные: 10:00–18:00',
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => _callPhone('+79208447732'),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Телефон',
                        style: TextStyle(
                          fontSize: 14,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.phone_outlined,
                            size: 16,
                            color: context.colors.brand,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '+7 (920) 844-77-32',
                            style: TextStyle(
                              fontSize: 14,
                              color: context.colors.brand,
                              fontWeight: FontWeight.w500,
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
        ],
      ),
    );
  }

  Widget _buildCourierInfo(Map<String, dynamic> data) {
    final address = data['address'] ?? '';
    final apartment = data['apartment'] ?? '';
    final floor = data['floor'] ?? '';
    final entrance = data['entrance'] ?? '';
    final doorphone = data['doorphone'] ?? '';
    final deliveryDate = data['delivery_date'] ?? '';
    final deliveryTime = data['delivery_time'] ?? '';

    return Container(
      width: double.infinity,
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Курьерская доставка',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 18,
                color: context.colors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (asString(address)?.isNotEmpty ?? false)
                          ? asString(address)!
                          : 'Адрес не указан',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if ((asString(apartment)?.isNotEmpty ?? false) ||
                        (asString(floor)?.isNotEmpty ?? false) ||
                        (asString(entrance)?.isNotEmpty ?? false))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Кв: $apartment'
                          // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                          // ignore: lines_longer_than_80_chars
                          '${(asString(floor)?.isNotEmpty ?? false) ? ', этаж: $floor' : ''}'
                          // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                          // ignore: lines_longer_than_80_chars
                          '${(asString(entrance)?.isNotEmpty ?? false) ? ', подъезд: $entrance' : ''}'
                          // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                          // ignore: lines_longer_than_80_chars
                          '${(asString(doorphone)?.isNotEmpty ?? false) ? ', домофон: $doorphone' : ''}',
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (asString(deliveryDate)?.isNotEmpty ?? false) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 18,
                    color: context.colors.brand,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                    // ignore: lines_longer_than_80_chars
                    'Доставим ${_formatDeliveryDate(asString(deliveryDate) ?? '')}'
                    // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                    // ignore: lines_longer_than_80_chars
                    '${(asString(deliveryTime)?.isNotEmpty ?? false) ? ' с ${asString(deliveryTime)!.replaceAll('-', ' до ')}' : ''}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPickupInfo(Map<String, dynamic> data) {
    final pointName = data['point_name'] ?? '';
    final pointAddress = data['point_address'] ?? '';
    final provider = data['provider'] ?? '';

    final fivepostExpiration = _order?['fivepost_expiration_date'];
    final cdekExpiration = _order?['cdek_storage_expiration_date'];
    final yandexExpiration = _order?['yandex_storage_expiration_date'];
    final ozonExpiration = _order?['ozon_storage_expiration_date'];
    final expirationDate =
        cdekExpiration ??
        yandexExpiration ??
        fivepostExpiration ??
        ozonExpiration;

    final yandexPickupCode = _order?['yandex_pickup_code'];
    final fivepostSecurityCode = _order?['fivepost_security_code'];
    final cdekDeliveryPoint = _order?['cdek_delivery_point'];

    final providerIcons = {
      'cdek': 'assets/images/CDEKLogo.png',
      'yandex': 'assets/images/YandexLogo.png',
      'fivepost': 'assets/images/5postlogo.png',
      'russian_post': 'assets/images/Pochalogo.png',
      'ozon': 'assets/images/OzonLogo.png',
    };
    final iconPath = providerIcons[provider];

    return Container(
      width: double.infinity,
      color: context.colors.surface,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Пункт выдачи',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.colors.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (iconPath != null)
                Container(
                  width: 44,
                  height: 44,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      iconPath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Center(
                        child: Text(
                          provider.toString().toUpperCase().length >= 2
                              ? provider.toString().toUpperCase().substring(
                                  0,
                                  2,
                                )
                              : '?',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (asString(pointName)?.isNotEmpty ?? false)
                          ? asString(pointName)!
                          : 'ПВЗ',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (asString(pointAddress)?.isNotEmpty ?? false) ...[
                      const SizedBox(height: 4),
                      Text(
                        asString(pointAddress) ?? '',
                        style: TextStyle(
                          fontSize: 14,
                          color: context.colors.textMuted,
                        ),
                      ),
                    ],
                    if ((cdekDeliveryPoint != null &&
                            cdekDeliveryPoint.toString().isNotEmpty) ||
                        (yandexPickupCode != null &&
                            yandexPickupCode.toString().isNotEmpty) ||
                        (fivepostSecurityCode != null &&
                            fivepostSecurityCode.toString().isNotEmpty)) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.brandLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.qr_code,
                              size: 14,
                              color: context.colors.brand,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Код выдачи: '
                              // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                              // ignore: lines_longer_than_80_chars
                              '${cdekDeliveryPoint ?? yandexPickupCode ?? fivepostSecurityCode}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: context.colors.brand,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (expirationDate != null &&
                        expirationDate.toString().isNotEmpty &&
                        _order?['status'] == 'ready_pickup') ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF9E6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.access_time,
                              size: 14,
                              color: Color(0xFF856404),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Срок хранения до: '
                              // reason: длинный отступ (глубоко вложенный виджет) / интерполяция
                              // ignore: lines_longer_than_80_chars
                              '${_formatExpirationDate(expirationDate.toString())}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF856404),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatExpirationDate(String dateStr) {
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
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } on Object catch (_) {
      return dateStr;
    }
  }

  String _formatDeliveryDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}.${date.month.toString().padLeft(2, '0')}';
    } on Object catch (_) {
      return dateStr;
    }
  }

  String _pluralItems(int n) {
    final m10 = n % 10;
    final m100 = n % 100;
    if (m10 == 1 && m100 != 11) return 'товар';
    if (m10 >= 2 && m10 <= 4 && (m100 < 10 || m100 >= 20)) {
      return 'товара';
    }
    return 'товаров';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 14, color: context.colors.textPrimary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(fontSize: 14),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
