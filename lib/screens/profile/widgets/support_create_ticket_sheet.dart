import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/support_ticket.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:material_ui/material_ui.dart';

const _logTag = 'SupportScreen';

/// Показывает шторку создания нового обращения в поддержку.
Future<void> showCreateSupportTicketSheet({
  required BuildContext context,
  required Future<void> Function() onReload,
  required void Function(SupportTicket ticket) onOpenTicket,
}) {
  final subjectController = TextEditingController();
  final messageController = TextEditingController();
  String? errorText;
  var isSubmitting = false;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useRootNavigator: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) => Container(
        margin: EdgeInsets.only(top: MediaQuery.of(ctx).padding.top + 40),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              Row(
                children: [
                  Icon(
                    Icons.support_agent,
                    color: context.colors.brand,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Новое обращение',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Опишите проблему и мы поможем',
                style: TextStyle(fontSize: 14, color: context.colors.textMuted),
              ),
              const SizedBox(height: 24),
              if (errorText != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: context.colors.errorBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: context.colors.errorText,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errorText!,
                          style: TextStyle(
                            color: context.colors.errorText,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                'Тема',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: subjectController,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Например: Проблема с заказом',
                  hintStyle: TextStyle(
                    color: context.colors.textDisabled,
                    fontSize: 15,
                  ),
                  filled: true,
                  fillColor: context.colors.surfaceAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: context.colors.brand,
                      width: 1.5,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Описание',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: messageController,
                maxLines: 4,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Опишите ситуацию — мы обязательно поможем',
                  hintStyle: TextStyle(
                    color: context.colors.textDisabled,
                    fontSize: 15,
                  ),
                  filled: true,
                  fillColor: context.colors.surfaceAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: context.colors.brand,
                      width: 1.5,
                    ),
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        side: BorderSide(color: context.colors.border),
                      ),
                      child: Text(
                        'Отмена',
                        style: TextStyle(
                          color: context.colors.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              if (subjectController.text.trim().isEmpty) {
                                setSheetState(
                                  () => errorText = 'Укажите тему обращения',
                                );
                                return;
                              }
                              if (messageController.text.trim().isEmpty) {
                                setSheetState(
                                  () => errorText = 'Опишите вашу проблему',
                                );
                                return;
                              }

                              setSheetState(() {
                                isSubmitting = true;
                                errorText = null;
                              });

                              try {
                                final result = await ApiService.post(
                                  '/api/support/create-ticket',
                                  {
                                    'subject': subjectController.text.trim(),
                                    'message': messageController.text.trim(),
                                  },
                                );

                                if (result.isFailure) {
                                  AppLogger.warning(
                                    _logTag,
                                    'create-ticket failed: '
                                    '${result.errorOrNull?.message}',
                                  );
                                  if (ctx.mounted) {
                                    setSheetState(
                                      () => errorText =
                                          result.errorOrNull?.userMessage ??
                                          'Ошибка создания обращения',
                                    );
                                  }
                                  return;
                                }

                                final data = result.valueOrNull?['data'];
                                if (data is! Map) {
                                  if (ctx.mounted) {
                                    setSheetState(
                                      () => errorText =
                                          'Ошибка создания обращения',
                                    );
                                  }
                                  return;
                                }

                                if (ctx.mounted) Navigator.pop(ctx);
                                unawaited(onReload());

                                final ticket = SupportTicket(
                                  id: (data['ticket_id'] as num?)?.toInt() ?? 0,
                                  subject: subjectController.text.trim(),
                                  status: (data['status'] as String?) ?? 'open',
                                  unread: 0,
                                  createdAt: DateTime.now().toIso8601String(),
                                );
                                onOpenTicket(ticket);
                              } on Exception catch (e, st) {
                                AppLogger.error(
                                  _logTag,
                                  'create-ticket unexpected error',
                                  e,
                                  st,
                                );
                                if (ctx.mounted) {
                                  setSheetState(
                                    () => errorText =
                                        'Ошибка соединения с сервером',
                                  );
                                }
                              } finally {
                                if (ctx.mounted) {
                                  setSheetState(() => isSubmitting = false);
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.colors.brand,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        isSubmitting ? 'Отправка...' : 'Отправить',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    ),
  );
}
