// lib/screens/profile/profile_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/route_observer.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/providers/profile_refresh_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/providers/waitlist_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/profile/favorite_brands_screen.dart';
import 'package:beauty_rosha/screens/profile/offline_purchases_screen.dart';
import 'package:beauty_rosha/screens/profile/orders_screen.dart';
import 'package:beauty_rosha/screens/profile/profile_controller.dart';
import 'package:beauty_rosha/screens/profile/profile_helpers.dart';
import 'package:beauty_rosha/screens/profile/profile_navigation.dart';
import 'package:beauty_rosha/screens/profile/purchases_screen.dart';
import 'package:beauty_rosha/screens/profile/reviews_screen.dart';
import 'package:beauty_rosha/screens/profile/viewed_products_screen.dart';
import 'package:beauty_rosha/screens/profile/waitlist_screen.dart';
import 'package:beauty_rosha/screens/profile/widgets/profile_body.dart';
import 'package:beauty_rosha/screens/profile/widgets/profile_header.dart';
import 'package:beauty_rosha/screens/profile/widgets/unauthorized_screen.dart';
import 'package:beauty_rosha/screens/profile/wishlist_screen.dart';
import 'package:beauty_rosha/widgets/common/qr_card.dart';
import 'package:beauty_rosha/widgets/refresh_overlay.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Профиль пользователя (табы: заказы, бонусы, настройки).
class ProfileScreen extends StatefulWidget {
  /// Создаёт [ProfileScreen].
  const ProfileScreen({super.key, this.initialTab});

  /// Начальный таб (deep-link).
  final String? initialTab;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with RouteAware, TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final ScrollController _scrollController = ScrollController();
  late final ProfileController _controller;
  bool? _lastAuthState;

  ProfileRefreshProvider? _profileRefreshProvider;
  bool _routeSubscribed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // RouteAware: подписка на возврат (didPopNext)
    if (!_routeSubscribed) {
      final route = ModalRoute.of(context);
      if (route is PageRoute) {
        routeObserver.subscribe(this, route);
        _routeSubscribed = true;
      }
    }

    // Слушатель ProfileRefreshProvider (смена tab / запрос снаружи)
    final refresh = context.read<ProfileRefreshProvider>();
    if (refresh != _profileRefreshProvider) {
      _profileRefreshProvider?.removeListener(_onExternalRefresh);
      _profileRefreshProvider = refresh;
      _profileRefreshProvider!.addListener(_onExternalRefresh);
    }
  }

  void _onExternalRefresh() {
    if (mounted) _controller.loadStats();
  }

  @override
  void didPopNext() {
    // Возврат из push-экрана (закрытие QrPopup, настроек и т.п.)
    if (mounted) _controller.loadStats();
  }

  @override
  void initState() {
    super.initState();

    if (widget.initialTab == 'reviews' || widget.initialTab == 'questions') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ProfileNavigation.openRestricted(context, const ReviewsScreen());
        }
      });
    } else if (widget.initialTab == 'wishlist') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ProfileNavigation.openRestricted(context, const WishlistScreen());
        }
      });
    } else if (widget.initialTab == 'waitlist') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ProfileNavigation.openRestricted(context, const WaitlistScreen());
        }
      });
    }

    _controller = ProfileController(
      this,
      _scrollController,
      contextGetter: () => context,
      isMounted: () => mounted,
      onStateChange: setState,
    );
    _scrollController.addListener(_controller.onScrollForRecommendations);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.loadData();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    _profileRefreshProvider?.removeListener(_onExternalRefresh);
    if (_routeSubscribed) {
      routeObserver.unsubscribe(this);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final auth = context.watch<AuthProvider>();

    if (_lastAuthState != null && _lastAuthState != auth.isLoggedIn) {
      _controller.resetStateForAuthChange();
      if (auth.isLoggedIn) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _controller.loadData();
        });
      }
    }
    _lastAuthState = auth.isLoggedIn;

    if (!auth.isLoggedIn && !auth.isLoading) {
      return const UnauthorizedScreen();
    }

    final user = auth.user;
    final notifications = context.watch<NotificationProvider>();
    final rec = context.watch<ProfileRecommendationProvider>();
    final wishlist = context.watch<WishlistProvider>();
    final waitlist = context.watch<WaitlistProvider>();
    final expiringBatches = context.watch<BonusProvider>().expiringBatches;
    final isLoading = _controller.isLoading;
    final statusBarHeight = MediaQuery.of(context).padding.top;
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
      child: Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: Stack(
          children: [
            RefreshIndicator(
              onRefresh: _controller.refreshAll,
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 100),
                child: ProfileBody(
                  statusBarHeight: statusBarHeight,
                  isLoading: isLoading,
                  bonusText: '${_controller.displayBonus}',
                  expiringText: profileExpiringText(expiringBatches),
                  expiringVisible: expiringBatches.isNotEmpty,
                  cardChild: _controller.isCardActive
                      ? QrCard(
                          data: _controller.cardNumber.isNotEmpty
                              ? _controller.cardNumber
                              : '0000',
                        )
                      : const QrCard(data: '0000', isActive: false),
                  orderPreviewKey: _controller.orderPreviewKey,
                  wishlistCount: wishlist.count,
                  toRateCount: _controller.toRateCount,
                  purchasesCount: _controller.purchasesCount,
                  waitlistCount: waitlist.count,
                  waitlistInStock: _controller.waitlistInStock,
                  favoriteBrandsSubtitle: _controller.favoriteBrandsSubtitle,
                  bannerUrl: _controller.profileBannerUrl,
                  bannerLinkUrl: _controller.bannerLinkUrl,
                  bannerLoading: _controller.bannerLoading,
                  bannerImageReady: _controller.bannerImageReady,
                  viewedProducts: _controller.viewedProducts,
                  viewedPageController: _controller.viewedPageController,
                  recommendationProducts: rec.products,
                  recommendationLoading: rec.isLoading,
                  recommendationHasMore: rec.hasMore,
                  onTapBonus: () => ProfileNavigation.openBonusHistory(context),
                  onTapCard: () => ProfileNavigation.openCardPopup(context),
                  onTapWishlist: () => ProfileNavigation.openRestricted(
                    context,
                    const WishlistScreen(),
                  ),
                  onTapToRate: () => ProfileNavigation.openRestricted(
                    context,
                    const ReviewsScreen(),
                  ),
                  onTapPurchases: () => ProfileNavigation.openRestricted(
                    context,
                    const PurchasesScreen(),
                  ),
                  onTapWaitlist: () => ProfileNavigation.openRestricted(
                    context,
                    const WaitlistScreen(),
                  ),
                  onTapOrders: () => ProfileNavigation.openRestricted(
                    context,
                    const OrdersScreen(),
                  ),
                  onTapOfflinePurchases: () => ProfileNavigation.openRestricted(
                    context,
                    const OfflinePurchasesScreen(),
                  ),
                  onTapFavoriteBrands: () => ProfileNavigation.openRestricted(
                    context,
                    const FavoriteBrandsScreen(),
                  ),
                  onTapReviews: () => ProfileNavigation.openRestricted(
                    context,
                    const ReviewsScreen(),
                  ),
                  onViewedAllTap: () {
                    _controller.pauseViewedAutoScroll();
                    ProfileNavigation.openRestricted(
                      context,
                      const ViewedProductsScreen(),
                    );
                  },
                  onViewedPanDown: _controller.onViewedPanDown,
                  onBannerTap: () => ProfileNavigation.openBanner(
                    context,
                    _controller.bannerLinkUrl,
                  ),
                ),
              ),
            ),
            ProfileHeader(
              user: user,
              notifications: notifications,
              topPadding: statusBarHeight,
              onTapSettings: () => ProfileNavigation.openSettings(context),
              onTapSupport: () => ProfileNavigation.openSupport(context),
              onTapNotifications: () =>
                  ProfileNavigation.openNotifications(context),
            ),
            Positioned(
              bottom: bottomPadding + 20,
              right: 40,
              child: ScrollToTopButton(scrollController: _scrollController),
            ),
            Positioned.fill(
              child: RefreshOverlay(
                visible: _controller.showRefreshOverlay,
                message: 'Обновляем профиль...',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
