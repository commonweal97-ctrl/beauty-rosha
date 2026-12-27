import 'dart:io';

import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/image_cache.dart';
import 'package:beauty_rosha/models/support_message.dart';
import 'package:beauty_rosha/screens/profile/support_chat/headset_icon_painter.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Пузырь сообщения чата поддержки (текст/файл/фото, статус, время).
class MessageBubble extends StatelessWidget {
  /// Создаёт пузырь.
  const MessageBubble({
    required this.message,
    required this.formatTime,
    this.onRetry,
    super.key,
  });

  /// Сообщение.
  final SupportMessage message;

  /// Формат времени.
  final String Function(String) formatTime;

  /// Колбэк повтора отправки.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final isMine = message.isMine;
    final hasFile = message.isFile;
    final hasText = (message.message ?? '').isNotEmpty;
    final showRetry = message.isFailed && onRetry != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: isMine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMine) _buildSupportAvatar(context),
          Flexible(
            child: Column(
              crossAxisAlignment: isMine
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (hasFile && message.isImage)
                  _buildImagePreview(context, isMine),
                if (hasFile && !message.isImage)
                  _buildFileAttachment(context, isMine),
                if (hasText)
                  _buildTextBubble(message.message!, isMine, context),
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (message.isPending)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              color: context.colors.textDisabled,
                            ),
                          ),
                        ),
                      if (showRetry)
                        GestureDetector(
                          onTap: onRetry,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              Icons.error_outline,
                              size: 14,
                              color: Colors.red[400],
                            ),
                          ),
                        ),
                      Text(
                        formatTime(message.createdAt),
                        style: TextStyle(
                          fontSize: 11,
                          color: context.colors.textDisabled,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isMine) _buildUserAvatar(context),
        ],
      ),
    );
  }

  Widget _buildImagePreview(BuildContext context, bool isMine) {
    final url = message.displayUrl;
    if (url.isEmpty) return const SizedBox.shrink();

    final isLocalFile =
        message.tempId != null &&
        message.attachmentUrl != null &&
        !message.attachmentUrl!.startsWith('http') &&
        !message.attachmentUrl!.startsWith('/uploads');

    Widget imageWidget;

    if (isLocalFile && File(message.attachmentUrl!).existsSync()) {
      imageWidget = Image.file(
        File(message.attachmentUrl!),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildImageError(context, isMine),
      );
    } else {
      imageWidget = AppCachedImage(
        imageUrl: url,
        fit: BoxFit.cover,
        memCacheWidth: imageCacheSize(context, size: 500),
        memCacheHeight: imageCacheSize(context, size: 334),
        maxWidthDiskCache: 500,
        maxHeightDiskCache: 500,
        fadeInDuration: const Duration(milliseconds: 150),
        placeholder: (_, _) => Container(
          color: isMine ? const Color(0xFFC9153E) : context.colors.border,
        ),
        errorWidget: (_, _, _) => _buildImageError(context, isMine),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 250),
          child: AspectRatio(aspectRatio: 3 / 2, child: imageWidget),
        ),
      ),
    );
  }

  Widget _buildImageError(BuildContext context, bool isMine) {
    return Container(
      width: 200,
      height: 100,
      color: isMine ? const Color(0xFFC9153E) : context.colors.border,
      child: Center(
        child: Icon(
          Icons.broken_image,
          color: context.colors.textDisabled,
          size: 32,
        ),
      ),
    );
  }

  Widget _buildFileAttachment(BuildContext context, bool isMine) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isMine ? const Color(0xFFC9153E) : context.colors.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.attach_file,
              size: 20,
              color: isMine ? Colors.white70 : context.colors.textSecondary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                message.attachmentName ?? 'Файл',
                style: TextStyle(
                  color: isMine ? Colors.white : context.colors.textPrimary,
                  fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextBubble(String text, bool isMine, BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.72,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isMine ? context.colors.brand : context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: (isMine ? context.colors.brand : Colors.black).withValues(
              alpha: isMine ? 0.15 : 0.04,
            ),
            blurRadius: isMine ? 8 : 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: _buildRichText(context, text, isMine),
    );
  }

  Widget _buildRichText(BuildContext context, String text, bool isMine) {
    final textColor = isMine ? Colors.white : context.colors.textPrimary;
    final linkColor = isMine ? const Color(0xFFFFD54F) : context.colors.link;

    final urlRegex = RegExp(r'https?://[^\s]+');
    final matches = urlRegex.allMatches(text);

    if (matches.isEmpty) {
      return Text(
        text,
        style: TextStyle(color: textColor, fontSize: 15, height: 1.45),
      );
    }

    final spans = <TextSpan>[];
    var lastEnd = 0;

    for (final match in matches) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }

      final url = match.group(0)!;
      spans.add(
        TextSpan(
          text: url,
          style: TextStyle(
            color: linkColor,
            fontSize: 15,
            height: 1.45,
            decoration: TextDecoration.underline,
            decorationColor: linkColor,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () async {
              final uri = Uri.parse(url);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
        ),
      );

      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }

    return Text.rich(
      TextSpan(
        style: TextStyle(color: textColor, fontSize: 15, height: 1.45),
        children: spans,
      ),
    );
  }

  Widget _buildSupportAvatar(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        color: context.colors.brandLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: CustomPaint(
          size: const Size(18, 18),
          painter: HeadsetIconPainter(color: context.colors.brand),
        ),
      ),
    );
  }

  Widget _buildUserAvatar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: SizedBox(
        width: 32,
        height: 32,
        child: Center(
          child: Icon(Icons.person, color: context.colors.brand, size: 24),
        ),
      ),
    );
  }
}
