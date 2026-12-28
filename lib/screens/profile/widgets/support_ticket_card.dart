import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/support_ticket.dart';
import 'package:material_ui/material_ui.dart';

/// Карточка обращения в поддержку.
class SupportTicketCard extends StatelessWidget {
  /// Создаёт карточку обращения.
  const SupportTicketCard({
    required this.ticket,
    required this.onTap,
    required this.formatDate,
    required this.formatTime,
    super.key,
  });

  /// Обращение.
  final SupportTicket ticket;

  /// Открывает чат обращения.
  final VoidCallback onTap;

  /// Форматирует дату.
  final String Function(String) formatDate;

  /// Форматирует время.
  final String Function(String) formatTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _statusBgColor(context, ticket.status),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _statusIcon(ticket.status),
                        size: 18,
                        color: _statusColor(context, ticket.status),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ticket.subject,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: context.colors.textPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatDate(ticket.createdAt)} в '
                            '${formatTime(ticket.createdAt)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _statusBgColor(context, ticket.status),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            ticket.statusText,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _statusColor(context, ticket.status),
                            ),
                          ),
                        ),
                        if (ticket.unread > 0) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.brand,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '+${ticket.unread}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _statusColor(BuildContext context, String status) {
    switch (status) {
      case 'open':
        return context.colors.infoText;
      case 'waiting_reply':
        return context.colors.warningText;
      case 'closed':
        return context.colors.textSecondary;
      default:
        return context.colors.textSecondary;
    }
  }

  Color _statusBgColor(BuildContext context, String status) {
    switch (status) {
      case 'open':
        return context.colors.infoBg;
      case 'waiting_reply':
        return context.colors.warningBg;
      case 'closed':
        return context.colors.surfaceAlt;
      default:
        return context.colors.surfaceAlt;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'open':
        return Icons.check_circle_outline;
      case 'waiting_reply':
        return Icons.hourglass_empty;
      case 'closed':
        return Icons.lock_outline;
      default:
        return Icons.help_outline;
    }
  }
}
