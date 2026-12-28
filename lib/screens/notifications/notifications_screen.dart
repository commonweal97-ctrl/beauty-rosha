// lib/screens/notifications/notifications_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/support_ticket.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/screens/catalog/catalog_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/product/product_detail_screen.dart';
import 'package:beauty_rosha/screens/profile/order_detail_screen.dart';
import 'package:beauty_rosha/screens/profile/profile_screen.dart';
import 'package:beauty_rosha/screens/profile/support_chat_screen.dart';
import 'package:beauty_rosha/screens/profile/support_screen.dart';
import 'package:beauty_rosha/services/notification_service.dart';
import 'package:beauty_rosha/services/push_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

part 'notifications_widgets.dart';

/// Уведомления (push/системные).
class NotificationsScreen extends StatefulWidget {
  /// Создаёт экран.
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with WidgetsBindingObserver {
  static const _logTag = 'NotificationsScreen';

  final NotificationService _notificationService = NotificationService();

  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  bool _hasMore = true;
  int _page = 1;
  bool _isDisposed = false;

  final ScrollController _scrollController = ScrollController();
  final Set<int> _deletingIds = {};
  final Map<int, Timer> _deleteTimers = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onScroll);

    _loadNotifications();

    _notificationService.clearBadge();
    Future.microtask(() {
      if (mounted) {
        context.read<NotificationProvider>().setUnreadCount(0);
      }
    });

    _notificationService.markAllAsRead().then((success) {
      if (!success) {
        AppLogger.warning(_logTag, 'markAllAsRead returned false (initState)');
      }
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _applyAllPendingDeletes();
    WidgetsBinding.instance.removeObserver(this);
    _cancelAllTimers();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_isDisposed) {
      _notificationService.clearBadge();
      _notificationService.markAllAsRead().then((success) {
        if (!success) {
          AppLogger.warning(_logTag, 'markAllAsRead returned false (resume)');
        }
      });
      Future.microtask(() {
        if (mounted) {
          context.read<NotificationProvider>().setUnreadCount(0);
        }
      });
      _refreshNotifications();
    }
  }

  Future<void> _refreshNotifications() async {
    _page = 1;
    _hasMore = true;
    await _loadNotifications();
    unawaited(_notificationService.clearBadge());
  }

  Future<void> _loadNotifications() async {
    if (_isLoading && _notifications.isNotEmpty) return;
    if (!_hasMore && _page > 1) return;

    setState(() => _isLoading = true);

    try {
      final result = await _notificationService.getNotifications(page: _page);
      if (!mounted) return;

      if (result['success'] == true && result['data'] != null) {
        final data = asMap(result['data']);
        final rawList = data?['notifications'];

        final notifications =
            asList<Map<String, dynamic>>(rawList) ?? <Map<String, dynamic>>[];

        setState(() {
          if (_page == 1) {
            _notifications = notifications;
          } else {
            _notifications.addAll(notifications);
          }
          _hasMore = asBool(data?['has_more']) ?? false;
          if (_hasMore) _page++;
          _isLoading = false;
        });
        return;
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'loadNotifications failed', e);
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 100) {
      _loadNotifications();
    }
  }

  void _handleNotificationTap(Map<String, dynamic> notification) {
    final link = notification['link'] as String?;
    if (link == null || link.isEmpty) return;

    final uri = Uri.tryParse(link);
    if (uri == null) return;

    if (link.contains('/profile#')) {
      final fragment = uri.fragment;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProfileScreen(initialTab: fragment),
        ),
      );
      return;
    }

    if (link == '/profile' || link.endsWith('/profile')) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
      return;
    }

    if (link.contains('/product/')) {
      final slug = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '';
      if (slug.isNotEmpty) {
        MainShell.push<void>(context, ProductDetailScreen(slug: slug));
        return;
      }
    }

    if (link.contains('/catalog')) {
      final categoryId = uri.queryParameters['category'] != null
          ? int.tryParse(uri.queryParameters['category']!)
          : null;
      final brand = uri.queryParameters['brand'];
      final sort = uri.queryParameters['sort'];
      final search = uri.queryParameters['search'];

      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => CatalogProvider(),
            child: CatalogScreen(
              initialCategoryId: categoryId,
              initialBrand: brand,
              initialSort: sort,
              searchQuery: search,
            ),
          ),
        ),
      );
      return;
    }

    if (link.contains('#support') || link == '/profile#support') {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SupportScreen()));
      return;
    }

    if (link.contains('/profile/support')) {
      final ticketIdStr = uri.queryParameters['ticket_id'];
      if (ticketIdStr != null) {
        final ticketId = int.tryParse(ticketIdStr);
        if (ticketId != null && ticketId > 0) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SupportChatScreen(
                ticket: SupportTicket(
                  id: ticketId,
                  subject: '',
                  status: '',
                  unread: 0,
                  createdAt: '',
                ),
              ),
            ),
          );
          return;
        }
      }
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SupportScreen()));
      return;
    }

    if (link.contains('order-detail')) {
      final orderId = uri.queryParameters['id'];
      if (orderId != null) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OrderDetailScreen(orderId: int.parse(orderId)),
          ),
        );
        return;
      }
    }

    PushService.onNotificationTap?.call(link);
  }

  int _getNotificationId(Map<String, dynamic> notification) {
    final id = notification['id'];
    if (id is int) return id;
    if (id is String) return int.tryParse(id) ?? 0;
    return 0;
  }

  void _startDelete(int notificationId) {
    if (notificationId == 0) return;
    if (_deletingIds.contains(notificationId)) {
      _cancelDelete(notificationId);
      return;
    }

    setState(() => _deletingIds.add(notificationId));

    final timer = Timer(const Duration(seconds: 5), () {
      if (mounted && _deletingIds.contains(notificationId)) {
        _confirmDelete(notificationId);
      }
    });

    _deleteTimers[notificationId] = timer;
  }

  void _cancelDelete(int notificationId) {
    _deleteTimers[notificationId]?.cancel();
    _deleteTimers.remove(notificationId);
    setState(() => _deletingIds.remove(notificationId));
  }

  void _undoAll() {
    final ids = _deletingIds.toList();
    for (final id in ids) {
      _cancelDelete(id);
    }
  }

  Future<void> _confirmDelete(int notificationId) async {
    _deleteTimers[notificationId]?.cancel();
    _deleteTimers.remove(notificationId);

    setState(() {
      _notifications.removeWhere(
        (n) => _getNotificationId(n) == notificationId,
      );
      _deletingIds.remove(notificationId);
    });

    try {
      final success = await _notificationService.deleteNotification(
        notificationId,
      );
      if (!success && mounted) {
        unawaited(_refreshNotifications());
        _showErrorSnackbar('Не удалось удалить уведомление');
      }
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'confirmDelete failed', e);
      if (mounted) {
        unawaited(_refreshNotifications());
        _showErrorSnackbar('Не удалось удалить уведомление');
      }
    }
  }

  void _applyAllPendingDeletes() {
    if (_deletingIds.isEmpty) return;
    final idsToDelete = _deletingIds.toList();
    _cancelAllTimers();

    setState(() {
      _notifications.removeWhere(
        (n) => idsToDelete.contains(_getNotificationId(n)),
      );
      _deletingIds.clear();
    });

    if (idsToDelete.isNotEmpty) {
      _notificationService.deleteNotifications(idsToDelete).then((success) {
        if (!success) {
          AppLogger.warning(_logTag, 'deleteNotifications returned false');
        }
      });
    }
  }

  void _cancelAllTimers() {
    for (final timer in _deleteTimers.values) {
      timer.cancel();
    }
    _deleteTimers.clear();
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    final utc = DateTime.tryParse(dateStr);
    if (utc == null) return dateStr;

    final local = utc.toLocal();
    final now = DateTime.now();
    final hours = local.hour.toString().padLeft(2, '0');
    final mins = local.minute.toString().padLeft(2, '0');
    final today = DateTime(now.year, now.month, now.day);
    final dateDay = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(dateDay).inDays;

    if (diffDays == 0) return 'Сегодня $hours:$mins';
    if (diffDays == 1) return 'Вчера $hours:$mins';
    return '${local.day.toString().padLeft(2, '0')}.'
        '${local.month.toString().padLeft(2, '0')}.'
        '${local.year} $hours:$mins';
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
      child: GestureDetector(
        onHorizontalDragEnd: (details) {
          if (details.primaryVelocity != null &&
              details.primaryVelocity! > 300) {
            Navigator.pop(context);
          }
        },
        child: Scaffold(
          backgroundColor: context.colors.surfaceAlt,
          body: Stack(
            children: [
              Positioned.fill(
                child: Column(
                  children: [
                    SizedBox(height: topPadding + 48),
                    Expanded(child: _buildBody(bottomPadding)),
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
                            Icons.arrow_forward_ios,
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
                            'Уведомления',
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
              if (_deletingIds.isNotEmpty) _buildUndoToast(bottomPadding),
            ],
          ),
        ),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: context.colors.textPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'order':
        return 'ЗАКАЗ';
      case 'payment':
        return 'ОПЛАТА';
      case 'bonus':
        return 'БОНУСЫ';
      case 'promotion':
        return 'АКЦИЯ';
      case 'support':
        return 'ПОДДЕРЖКА';
      default:
        return 'УВЕДОМЛЕНИЕ';
    }
  }
}
