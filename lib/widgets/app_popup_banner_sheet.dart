// lib/widgets/app_popup_banner_sheet.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/models/app_popup_banner.dart';
import 'package:beauty_rosha/services/app_popup_service.dart'
    show AppPopupService;
import 'package:beauty_rosha/services/deep_link_handler.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom-sheet pop-up баннера приложения.
/// Показывается из [AppPopupService.showIfNeeded] после первого кадра.
/// Стиль — как у попапов проекта (_ReviewPromptSheet): top-radius 32,
/// отступы 28 по бокам, drag handle. Картинка — внутри контейнера
/// со своими скруглениями (не на всю ширину шита).
class AppPopupBannerSheet extends StatelessWidget {
  /// Создаёт [AppPopupBannerSheet].
  const AppPopupBannerSheet({required this.banner, super.key});
  static const _logTag = 'AppPopupBannerSheet';

  /// Баннер (из /api/banners/app-popup).
  final AppPopupBanner banner;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasCta = (banner.ctaText ?? '').trim().isNotEmpty;
    final ctaLabel = hasCta ? banner.ctaText!.trim() : 'Подробнее';

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Картинка внутри контейнера — свои скругления
              if (banner.fullImageUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: 21 / 9,
                    child: Image.network(
                      banner.fullImageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return ColoredBox(
                          color: colors.surfaceAlt,
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      },
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: colors.surfaceAlt,
                        child: Icon(
                          Icons.image_not_supported,
                          size: 48,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              // Заголовок
              if (banner.title.isNotEmpty)
                Text(
                  banner.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                    letterSpacing: -0.6,
                    height: 1.2,
                  ),
                ),
              // Подзаголовок
              if ((banner.subtitle ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  banner.subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: colors.textSecondary,
                    height: 1.4,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
              const SizedBox(height: 32),
              // CTA
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.brand,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    final link = banner.linkUrl?.trim() ?? '';
                    if (link.isEmpty) return;
                    try {
                      DeepLinkHandler.handleUri(Uri.parse(link));
                    } on Exception catch (e, st) {
                      AppLogger.error(
                        _logTag,
                        'CTA handle failed for "$link": $e',
                        st,
                      );
                    }
                  },
                  child: Text(
                    ctaLabel,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
