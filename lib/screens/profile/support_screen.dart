// lib/screens/profile/support_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/support_ticket.dart';
import 'package:beauty_rosha/providers/menu_provider.dart';
import 'package:beauty_rosha/providers/support_badge_provider.dart';
import 'package:beauty_rosha/screens/profile/support_chat_screen.dart';
import 'package:beauty_rosha/screens/profile/widgets/support_create_ticket_sheet.dart';
import 'package:beauty_rosha/screens/profile/widgets/support_empty_view.dart';
import 'package:beauty_rosha/screens/profile/widgets/support_header.dart';
import 'package:beauty_rosha/screens/profile/widgets/support_ticket_card.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Экран поддержки (тикеты).
class SupportScreen extends StatefulWidget {
  /// Создаёт экран.
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const _logTag = 'SupportScreen';

  List<SupportTicket> _tickets = [];
  bool _isLoading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadTickets();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _loadTickets(),
    );

    // Сбрасываем бейдж непрочитанных сообщений поддержки.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SupportBadgeProvider>().markAsRead();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    final result = await ApiService.get('/api/support/my-tickets');

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadTickets failed: ${result.errorOrNull?.message}',
      );
      setState(() => _isLoading = false);
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() => _isLoading = false);
      return;
    }

    final ticketsRaw = data['tickets'];
    final ticketsData = ticketsRaw is List ? ticketsRaw : const <dynamic>[];

    setState(() {
      _tickets = ticketsData
          .whereType<Map<String, dynamic>>()
          .map(SupportTicket.fromJson)
          .toList();
      _isLoading = false;
    });
  }

  void _openTicket(SupportTicket ticket) {
    try {
      context.read<MenuProvider>().close();
    } on Exception catch (_) {
      // Меню может быть не подключено — не критично.
    }

    Navigator.of(context, rootNavigator: true)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => SupportChatScreen(ticket: ticket),
          ),
        )
        .then((_) => _loadTickets());
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr.replaceFirst(' ', 'T'));
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inDays == 0) return 'Сегодня';
      if (diff.inDays == 1) return 'Вчера';
      if (diff.inDays < 7) return '${diff.inDays} дн. назад';

      return '${date.day.toString().padLeft(2, '0')}.'
          '${date.month.toString().padLeft(2, '0')}.${date.year}';
    } on Exception catch (_) {
      return dateStr;
    }
  }

  String _formatTime(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr.replaceFirst(' ', 'T'));
      return '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } on Exception catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: context.colors.background,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: Stack(
          children: [
            Positioned.fill(
              child: Column(
                children: [
                  SizedBox(height: topPadding + 56),
                  Expanded(
                    child: _isLoading
                        ? Center(
                            child: CircularProgressIndicator(
                              color: context.colors.brand,
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadTickets,
                            color: context.colors.brand,
                            child: _tickets.isEmpty
                                ? const SupportEmptyView()
                                : ListView.builder(
                                    padding: const EdgeInsets.all(12),
                                    itemCount: _tickets.length,
                                    itemBuilder: (context, index) {
                                      final ticket = _tickets[index];
                                      return SupportTicketCard(
                                        ticket: ticket,
                                        onTap: () => _openTicket(ticket),
                                        formatDate: _formatDate,
                                        formatTime: _formatTime,
                                      );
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
              child: SupportHeader(
                topPadding: topPadding,
                onBack: () => Navigator.of(context).pop(),
                onCreate: () => showCreateSupportTicketSheet(
                  context: context,
                  onReload: _loadTickets,
                  onOpenTicket: _openTicket,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
