import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Панель ввода чата поддержки (вложение + поле + отправка).
class InputArea extends StatelessWidget {
  /// Создаёт панель.
  const InputArea({
    required this.controller,
    required this.focusNode,
    required this.isClosed,
    required this.isUploading,
    required this.onAttach,
    required this.onSend,
    required this.onChanged,
    super.key,
  });

  /// Контроллер поля ввода.
  final TextEditingController controller;

  /// Фокус поля.
  final FocusNode focusNode;

  /// Обращение закрыто.
  final bool isClosed;

  /// Идёт загрузка файла.
  final bool isUploading;

  /// Колбэк «прикрепить файл».
  final VoidCallback onAttach;

  /// Колбэк «отправить».
  final VoidCallback onSend;

  /// Колбэк изменения текста.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final hasText = controller.text.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _AttachButton(isUploading: isUploading, onTap: onAttach),
              Expanded(
                child: _TextField(
                  controller: controller,
                  focusNode: focusNode,
                  isClosed: isClosed,
                  onChanged: onChanged,
                ),
              ),
              const SizedBox(width: 8),
              _SendButton(hasText: hasText, onTap: onSend),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttachButton extends StatelessWidget {
  const _AttachButton({required this.isUploading, required this.onTap});
  final bool isUploading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isUploading ? null : onTap,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: Icon(
              Icons.camera_alt,
              size: 22,
              color: isUploading
                  ? context.colors.textDisabled
                  : context.colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    required this.focusNode,
    required this.isClosed,
    required this.onChanged,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isClosed;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: focusNode.hasFocus
              ? context.colors.brand.withValues(alpha: 0.3)
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        maxLines: 5,
        minLines: 1,
        textInputAction: TextInputAction.newline,
        textCapitalization: TextCapitalization.sentences,
        style: TextStyle(
          fontSize: 15,
          color: context.colors.textPrimary,
          height: 1.4,
        ),
        decoration: InputDecoration(
          hintText: isClosed
              ? 'Обращение закрыто. Напишите, чтобы открыть...'
              : 'Сообщение...',
          hintStyle: TextStyle(
            color: context.colors.textDisabled,
            fontSize: 15,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        ),
        onChanged: (_) => onChanged(),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.hasText, required this.onTap});
  final bool hasText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: hasText ? context.colors.brand : context.colors.border,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: hasText ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: Icon(
              Icons.arrow_upward,
              color: hasText ? Colors.white : context.colors.textMuted,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
