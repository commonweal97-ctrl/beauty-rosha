import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/screens/profile/widgets/order_gradient_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bottom-sheet трекинга заказа (история статусов + ссылка на отслеживание).
class OrderTrackingSheet extends StatelessWidget {
  /// Создаёт sheet.
  const OrderTrackingSheet({
    required this.history,
    required this.url,
    required this.isLoading,
    required this.onClose,
    super.key,
  });

  /// История статусов.
  final List<Map<String, dynamic>> history;

  /// Ссылка на отслеживание (может быть null).
  final String? url;

  /// Идёт загрузка.
  final bool isLoading;

  /// Закрыть sheet.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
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
                  onPressed: onClose,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.colors.border),
          if (isLoading)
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
                      child: OrderGradientButton(
                        text: 'Отследить на сайте',
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF97316), Color(0xFFEA580C)],
                        ),
                        shadowColor: const Color(0xFFF97316),
                        icon: Icons.open_in_new,
                        onTap: () async {
                          final uri = Uri.parse(url!);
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
                    final eventStr =
                        '${event['date'] ?? ''} · ${event['time'] ?? ''}';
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
                                    eventStr,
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
}
