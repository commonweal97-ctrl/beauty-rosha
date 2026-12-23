// lib/screens/profile/profile_banner.dart
import 'package:beauty_rosha/core/app_cached_image.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

// ========================================================================
// SHIMMER WIDGET
// ========================================================================

/// Shimmer-заглушка профиля (загрузка).
class ProfileShimmerWidget extends StatefulWidget {
  /// Создаёт shimmer.
  const ProfileShimmerWidget({super.key});
  @override
  State<ProfileShimmerWidget> createState() => _ProfileShimmerWidgetState();
}

class _ProfileShimmerWidgetState extends State<ProfileShimmerWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _animation = Tween<double>(
      begin: -2,
      end: 2,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(_animation.value - 1, 0),
              end: Alignment(_animation.value, 0),
              colors: [
                context.colors.surfaceAlt,
                context.colors.border,
                context.colors.surfaceAlt,
              ],
            ),
          ),
        );
      },
    );
  }
}

// ========================================================================
// ANIMATED BANNER WRAPPER
// ========================================================================

/// Обёртка анимированного баннера профиля.
class ProfileAnimatedBannerWrapper extends StatelessWidget {
  /// Создаёт обёртку.
  const ProfileAnimatedBannerWrapper({
    required this.child,
    required this.isLoaded,
    super.key,
  });

  /// Дочерний виджет.
  final Widget child;

  /// Загружено ли.
  final bool isLoaded;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.05),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

// ========================================================================
// PROFILE BANNER WIDGET
// ========================================================================

/// Баннер профиля (`/api/banners/profile`).
class ProfileBanner extends StatelessWidget {
  /// Создаёт баннер.
  const ProfileBanner({
    super.key,
    this.bannerUrl,
    this.linkUrl,
    this.isLoading = false,
    this.imageReady = false,
    this.onTap,
  });

  /// URL картинки.
  final String? bannerUrl;

  /// Дедлинк.
  final String? linkUrl;

  /// Загрузка.
  final bool isLoading;

  /// Картинка готова.
  final bool imageReady;

  /// Тап.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (isLoading ||
        (bannerUrl != null && bannerUrl!.isNotEmpty && !imageReady)) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: ProfileAnimatedBannerWrapper(
          isLoaded: false,
          child: Container(
            key: const ValueKey('banner_skeleton'),
            height: 160,
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: const ProfileShimmerWidget(),
            ),
          ),
        ),
      );
    }

    if (bannerUrl == null || bannerUrl!.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: ProfileAnimatedBannerWrapper(
          isLoaded: true,
          child: _buildDefaultBanner(),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ProfileAnimatedBannerWrapper(
        isLoaded: true,
        child: GestureDetector(
          onTap: onTap,
          child: ClipRRect(
            key: const ValueKey('banner_image'),
            borderRadius: BorderRadius.circular(16),
            child: AppCachedImage(
              imageUrl: bannerUrl!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 160,
              fadeInDuration: Duration.zero,
              placeholder: (_, _) => const ProfileShimmerWidget(),
              errorWidget: (_, _, _) => _buildDefaultBanner(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultBanner() {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          key: const ValueKey('banner_default'),
          width: double.infinity,
          height: 160,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.colors.brandLight,
                Color.lerp(
                  context.colors.brandLight,
                  context.colors.brand,
                  isDark ? 0.22 : 0.05,
                )!,
              ],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(
              'Специальные предложения и акции',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? context.colors.brandDark : context.colors.brand,
              ),
            ),
          ),
        );
      },
    );
  }
}
