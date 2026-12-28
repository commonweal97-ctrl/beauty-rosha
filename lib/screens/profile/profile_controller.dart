// lib/screens/profile/profile_controller.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/providers/waitlist_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/profile/profile_banner_image_loader.dart';
import 'package:beauty_rosha/screens/profile/profile_helpers.dart';
import 'package:beauty_rosha/screens/profile/profile_viewed_carousel.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/widgets/common/card_activation_animation.dart';
import 'package:beauty_rosha/widgets/common/cat_bcard_hint.dart';
import 'package:beauty_rosha/widgets/order_preview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Общий таймаут на всю операцию загрузки профиля.
const Duration _kProfileLoadTimeout = Duration(seconds: 15);

const _logTag = 'ProfileScreen';

/// Фаза загрузки профиля.
enum _ProfileLoadPhase { idle, loading, loaded }

/// Состояние и загрузка данных экрана профиля.
class ProfileController {
  /// Создаёт контроллер профиля.
  ProfileController(
    this._vsync,
    this._scrollController, {
    required BuildContext Function() contextGetter,
    required bool Function() isMounted,
    required this.onStateChange,
  }) : _context = contextGetter,
       _isMounted = isMounted {
    _initAnimationControllers();
    _viewedCarousel = ProfileViewedCarousel(
      isMounted: isMounted,
      itemCount: () => _viewedProducts.length,
    );
  }

  final TickerProvider _vsync;
  final ScrollController _scrollController;
  final BuildContext Function() _context;
  final bool Function() _isMounted;

  /// Колбэк перерисовки экрана.
  final void Function(VoidCallback) onStateChange;

  // ---- Данные профиля ----
  int _bonusBalance = 0;
  int _displayBonus = 0;
  int _favoriteBrandsCount = 0;
  int _purchasesCount = 0;
  int _toRateCount = 0;
  int _waitlistInStock = 0;
  String _cardStatus = 'Не активирована';
  final GlobalKey _cardTileKey = GlobalKey();
  bool _hasCard = false;
  String _cardNumber = '';

  // ---- Баннер ----
  String? _profileBannerUrl;
  String? _bannerLinkUrl;
  bool _bannerLoading = true;
  bool _bannerImageReady = false;
  final ProfileBannerImageLoader _bannerImageLoader =
      ProfileBannerImageLoader();

  // ---- Состояние загрузки ----
  _ProfileLoadPhase _phase = _ProfileLoadPhase.idle;
  Future<void>? _loadingFuture;

  // ---- Анимация бонусов ----
  AnimationController? _bonusAnimController;
  Animation<double>? _bonusAnimation;

  // ---- Скролл и рекомендации ----
  final GlobalKey<OrderPreviewState> _orderPreviewKey =
      GlobalKey<OrderPreviewState>();
  bool _isRefreshing = false;
  bool _showRefreshOverlay = false;

  // ---- Просмотренные ----
  List<Product> _viewedProducts = [];
  bool _viewedLoading = false;
  late final ProfileViewedCarousel _viewedCarousel;

  /// Баланс бонусов (для анимации).
  int get displayBonus => _displayBonus;

  /// Количество покупок.
  int get purchasesCount => _purchasesCount;

  /// Количество товаров к оценке.
  int get toRateCount => _toRateCount;

  /// Количество позиций листа ожидания в наличии.
  int get waitlistInStock => _waitlistInStock;

  /// Подпись количества любимых брендов.
  String get favoriteBrandsSubtitle =>
      '$_favoriteBrandsCount ${pluralizeProfileBrands(_favoriteBrandsCount)}';

  /// Активна ли карта.
  bool get isCardActive => _cardStatus == 'Активна';

  /// Номер карты.
  String get cardNumber => _cardNumber;

  /// URL баннера.
  String? get profileBannerUrl => _profileBannerUrl;

  /// Ссылка баннера.
  String? get bannerLinkUrl => _bannerLinkUrl;

  /// Загрузка баннера.
  bool get bannerLoading => _bannerLoading;

  /// Картинка баннера готова.
  bool get bannerImageReady => _bannerImageReady;

  /// Идёт загрузка профиля.
  bool get isLoading => _phase != _ProfileLoadPhase.loaded;

  /// Показывать оверлей обновления.
  bool get showRefreshOverlay => _showRefreshOverlay;

  /// Просмотренные товары.
  List<Product> get viewedProducts => _viewedProducts;

  /// Контроллер карусели просмотренных.
  PageController get viewedPageController => _viewedCarousel.pageController;

  /// Ключ блока активного заказа.
  GlobalKey<OrderPreviewState> get orderPreviewKey => _orderPreviewKey;

  void _update(VoidCallback fn) {
    if (!_isMounted()) return;
    onStateChange(fn);
  }

  /// Сбрасывает флаги при смене авторизации (вызывается из build).
  void resetStateForAuthChange() {
    _phase = _ProfileLoadPhase.idle;
    _bannerLoading = true;
    _bannerImageReady = false;
  }

  /// Тап по карусели просмотренных — пауза автопрокрутки.
  void onViewedPanDown() => _viewedCarousel.onPanDown();

  /// Пауза автопрокрутки просмотренных.
  void pauseViewedAutoScroll() => _viewedCarousel.pause();

  /// Прокрутка к рекомендациям.
  void onScrollForRecommendations() {
    final scrollController = _scrollController;
    if (scrollController.position.pixels >=
        scrollController.position.maxScrollExtent - 400) {
      final rec = _context().read<ProfileRecommendationProvider>();
      if (!rec.isLoading && rec.hasMore) rec.loadRecommendations();
    }
  }

  void _initAnimationControllers() {
    _bonusAnimController?.dispose();
    _bonusAnimController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: _vsync,
    );
    _bonusAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _bonusAnimController!, curve: Curves.easeOut),
    );
  }

  /// Обновляет весь профиль (pull-to-refresh).
  Future<void> refreshAll() async {
    if (_isRefreshing) return;
    _isRefreshing = true;

    _update(() => _showRefreshOverlay = true);

    try {
      await Future.wait([
        loadData(),
        _safeRefreshRecommendations(),
        _safeRefreshOrderPreview(),
      ]);
      _viewedCarousel.reset();
    } finally {
      _isRefreshing = false;
      _update(() => _showRefreshOverlay = false);
    }
  }

  Future<void> _safeRefreshRecommendations() async {
    try {
      await _context().read<ProfileRecommendationProvider>().refresh();
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'refresh recommendations failed', e, st);
    }
  }

  Future<void> _safeRefreshOrderPreview() async {
    try {
      await _orderPreviewKey.currentState?.refresh();
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'refresh order preview failed', e, st);
    }
  }

  /// Загружает профиль.
  Future<void> loadData() {
    if (_loadingFuture != null) return _loadingFuture!;
    _loadingFuture = _doLoadData().whenComplete(() {
      _loadingFuture = null;
    });
    return _loadingFuture!;
  }

  Future<void> _doLoadData() async {
    final auth = _context().read<AuthProvider>();

    if (!auth.isLoggedIn) {
      _update(() => _phase = _ProfileLoadPhase.loaded);
      return;
    }

    _update(() {
      _phase = _ProfileLoadPhase.loading;
      _bannerLoading = true;
      _bannerImageReady = false;
    });

    try {
      await _loadAllParts().timeout(_kProfileLoadTimeout);
    } on TimeoutException {
      AppLogger.warning(_logTag, 'Profile load timed out, showing partial');
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'Profile load failed', e, st);
    }

    if (!_isMounted()) return;
    _update(() => _phase = _ProfileLoadPhase.loaded);
  }

  Future<void> _loadAllParts() async {
    unawaited(prepareProfileSession());

    await loadStats();
    await _loadBanner();

    await Future.wait([_loadViewedProducts(), _loadProviderCounts()]);

    await _safeLoadRecommendations();
  }

  Future<void> _safeLoadRecommendations() async {
    try {
      final rec = _context().read<ProfileRecommendationProvider>();
      if (!rec.isLoaded && !rec.isLoading) {
        await rec.loadRecommendations();
      }
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'loadRecommendations failed', e, st);
    }
  }

  /// Загружает статистику профиля.
  Future<void> loadStats() async {
    final result = await profileGetWithRetry('/api/profile/stats');
    if (!_isMounted()) return;

    final context = _context();
    result
      ..onSuccess((data) {
        final payload = asMap(data['data']) ?? {};
        final wasActive = _hasCard && _cardStatus == 'Активна';
        final waitlistCount = asInt(payload['waitlist_count']);
        _update(() {
          _bonusBalance = asInt(payload['bonus_balance']) ?? 0;
          _purchasesCount = asInt(payload['purchases_count']) ?? 0;
          _toRateCount = asInt(payload['to_rate_count']) ?? 0;
          _hasCard = asBool(payload['has_card']) ?? false;
          _cardNumber = asString(payload['card_number']) ?? '';
          _waitlistInStock = asInt(payload['waitlist_in_stock']) ?? 0;
          if (_hasCard) {
            _cardStatus = asString(payload['card_status']) == 'active'
                ? 'Активна'
                : 'Ожидает активации';
          }
        });
        if (waitlistCount != null) {
          final waitlist = context.read<WaitlistProvider>();
          if (waitlist.count != waitlistCount) {
            waitlist.setInitialCount(waitlistCount);
          }
        }
        _animateBonus();

        // 🎉 Первое открытие профиля после активации — премиум-анимация
        final isNowActive = _hasCard && _cardStatus == 'Активна';
        if (isNowActive && !wasActive && _isMounted()) {
          _scheduleCardActivationAnimation(attempt: 0);
        } else if (!isNowActive) {
          // Карта не активна — сбрасываем флаги, чтобы при следующей
          // активации анимация и Аля показались снова
          CardActivationAnimation.reset();
          CatBCardHint.reset();
        }
      })
      ..onFailure((e) {
        AppLogger.warning(_logTag, 'profile/stats failed: ${e.message}');
      });
  }

  /// Запуск анимации активации карты с retry: ждём, пока плитка
  /// появится в дереве (currentContext != null). Максимум 30 попыток.
  void _scheduleCardActivationAnimation({required int attempt}) {
    if (!_isMounted()) return;
    if (attempt > 30) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_isMounted()) return;
      final ctx = _cardTileKey.currentContext;
      if (ctx == null) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (!_isMounted()) return;
        _scheduleCardActivationAnimation(attempt: attempt + 1);
        return;
      }
      final box = ctx.findRenderObject();
      if (box is! RenderBox) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (!_isMounted()) return;
        _scheduleCardActivationAnimation(attempt: attempt + 1);
        return;
      }
      final topLeft = box.localToGlobal(Offset.zero);
      final cardRect = topLeft & box.size;
      final context = _context();
      unawaited(
        CardActivationAnimation.maybeShow(
          context,
          cardNumber: _cardNumber,
          cardRect: cardRect,
          onClose: () {
            if (_isMounted()) {
              CatBCardHint.maybeShow(_context());
            }
          },
        ),
      );
    });
  }

  Future<void> _loadBanner() async {
    final result = await profileGetWithRetry('/api/banners/profile');
    if (!_isMounted()) return;

    if (result.isFailure) {
      _update(() => _bannerLoading = false);
      return;
    }

    final banners =
        asList<Map<String, dynamic>>(
          asMap(result.valueOrNull?['data'])?['banners'],
        ) ??
        const [];
    if (banners.isEmpty) {
      _update(() => _bannerLoading = false);
      return;
    }

    final banner = banners.first;
    final rawUrl = asString(banner['image_url']) ?? '';
    final fullUrl = rawUrl.isNotEmpty && !rawUrl.startsWith('http')
        ? CdnService.imageUrl(rawUrl)
        : rawUrl;

    if (fullUrl.isEmpty) {
      _update(() => _bannerLoading = false);
      return;
    }

    _update(() {
      _profileBannerUrl = fullUrl;
      _bannerLinkUrl = asString(banner['link_url']) ?? '';
    });
    _preloadBannerImage();
  }

  Future<void> _loadViewedProducts() async {
    if (_viewedLoading) return;
    _viewedLoading = true;

    try {
      final result = await profileGetWithRetry(
        '/api/products/viewed',
        queryParams: {'limit': '10'},
        maxAttempts: 2,
      );

      if (!_isMounted()) return;
      result.onSuccess((data) {
        final list =
            asList<Map<String, dynamic>>(asMap(data['data'])?['products']) ??
            const [];
        _update(() {
          _viewedProducts = list.map(Product.fromJson).toList();
        });
        Future<void>.delayed(const Duration(milliseconds: 300), () {
          if (_isMounted()) _viewedCarousel.reset();
        });
      });
    } finally {
      _viewedLoading = false;
    }
  }

  Future<void> _loadProviderCounts() async {
    final context = _context();
    await Future.wait([
      safeProfileProviderCall(
        () => context.read<NotificationProvider>().loadUnreadCount(),
      ),
      safeProfileProviderCall(
        () => context.read<WishlistProvider>().loadCount(),
      ),
      safeProfileProviderCall(
        () => context.read<FavoriteBrandsProvider>().loadCount(),
      ),
    ]);

    if (!_isMounted()) return;
    try {
      final fb = _context().read<FavoriteBrandsProvider>().count;
      if (_isMounted()) {
        _update(() {
          _favoriteBrandsCount = fb;
        });
      }
    } on Exception catch (_) {}
  }

  void _preloadBannerImage() {
    _bannerImageLoader.preload(
      _profileBannerUrl,
      isMounted: _isMounted,
      onStateChanged: ({ready, loading}) {
        _update(() {
          if (ready != null) _bannerImageReady = ready;
          if (loading != null) _bannerLoading = loading;
        });
      },
    );
  }

  void _animateBonus() {
    if (_bonusAnimController == null || !_isMounted()) return;
    _displayBonus = 0;
    _bonusAnimController!.forward(from: 0);
    _bonusAnimation?.addListener(() {
      _update(
        () => _displayBonus = (_bonusBalance * _bonusAnimation!.value).round(),
      );
    });
  }

  /// Освобождает ресурсы контроллера.
  void dispose() {
    _viewedCarousel.dispose();
    _bonusAnimController?.dispose();
    _bannerImageLoader.dispose();
  }
}
