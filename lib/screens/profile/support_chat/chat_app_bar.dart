import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/support_ticket.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Строит AppBar чата поддержки для тикета.
PreferredSizeWidget buildSupportChatAppBar({
  required BuildContext context,
  required SupportTicket ticket,
  required bool isClosed,
  required VoidCallback onBack,
}) {
  return AppBar(
    leading: IconButton(
      icon: const Icon(Icons.arrow_back, color: Colors.white),
      onPressed: onBack,
    ),
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ticket.subject,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        Row(
          children: [
            Text(
              'Обращение #${ticket.id}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isClosed
                    ? Colors.white24
                    : context.colors.success.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isClosed ? 'Закрыто' : 'Открыто',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
    backgroundColor: context.colors.brand,
    systemOverlayStyle: SystemUiOverlayStyle.light,
    elevation: 0,
  );
}
