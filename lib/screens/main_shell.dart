// lib/screens/main_shell.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/navigation.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/menu_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/providers/profile_refresh_provider.dart';
import 'package:beauty_rosha/providers/rateable_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/screens/cart/cart_screen.dart';
import 'package:beauty_rosha/screens/catalog/home_screen.dart';
import 'package:beauty_rosha/screens/main_shell_app_review.dart';
import 'package:beauty_rosha/screens/main_shell_cart_sync.dart';
import 'package:beauty_rosha/screens/main_shell_city_hint.dart';
import 'package:beauty_rosha/screens/main_shell_links.dart';
import 'package:beauty_rosha/screens/main_shell_menu_precache.dart';
import 'package:beauty_rosha/screens/main_shell_push.dart';
import 'package:beauty_rosha/screens/main_shell_version_check.dart';
import 'package:beauty_rosha/screens/notifications/notifications_screen.dart';
import 'package:beauty_rosha/screens/profile/profile_screen.dart';
import 'package:beauty_rosha/screens/widgets/main_shell_body.dart';
import 'package:beauty_rosha/screens/widgets/main_shell_menu_tab.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/app_popup_service.dart';
import 'package:beauty_rosha/services/connectivity_service.dart';
import 'package:beauty_rosha/services/deep_link_handler.dart';
import 'package:beauty_rosha/services/deep_link_service.dart';
import 'package:beauty_rosha/services/push_service.dart';
import 'package:beauty_rosha/widgets/network_error_banner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Маркер для экранов, которые должны открываться НАД BottomNav
/// (полноэкранно, как ProductDetail, Checkout и т.п.).
///
/// Использование:
/// ```dart
/// MainShell.push<void>(context, MyScreen(), fullscreen: true);
/// ```
class FullscreenRoute extends MaterialPageRoute<void> {
  /// Полноэкранный маршрут.
  FullscreenRoute({required super.builder}) : super(fullscreenDialog: true);
}

/// Корневой shell (навигация, вкладки, health).
class MainShell extends StatefulWidget {
  /// Создаёт shell.
  const MainShell({super.key});

  /// 🔥 Глобальный notifier активной вкладки.
  /// Изменение value → MainShell переключает PageView.
  static final ValueNotifier<int> tabNotifier = ValueNotifier<int>(0);

  /// 🔥 Публичное API навигации — работает из любого места приложения.
  ///
  /// По умолчанию экран открывается **в текущей вкладке** (BottomNav виден) —
  /// как в Ozon/WB. Если `fullscreen: true` — экран откроется **над всем
  /// приложением** (BottomNav скрыт, как ProductDetail).
  static Future<T?> push<T>(
    BuildContext context,
    Widget page, {
    bool fullscreen = false,
  }) {
    // Полноэкранный режим — пушим в корневой Navigator.
    if (fullscreen) {
      final rootNav = appNavigatorKey.currentState;
      if (rootNav != null) {
        return rootNav.push<T>(MaterialPageRoute<T>(builder: (_) => page));
      }
    }

    // Обычный режим — пушим в навигатор текущей вкладки.
    final state = _MainShellState._instance;
    if (state != null) {
      final nav = state._navigatorKeys[state._currentIndex].currentState;
      if (nav != null) {
        return nav.push<T>(MaterialPageRoute<T>(builder: (_) => page));
      }
    }

    // Fallback — если MainShell ещё не готов.
    final rootNav = appNavigatorKey.currentState;
    if (rootNav != null) {
      return rootNav.push<T>(MaterialPageRoute<T>(builder: (_) => page));
    }

    return Future<T?>.value();
  }

  /// Alias для [push] — оставлен для совместимости со старым кодом.
  static Future<T?> pushWithResult<T>(
    BuildContext context,
    Widget page, {
    bool fullscreen = false,
  }) {
    return push<T>(context, page, fullscreen: fullscreen);
  }

  /// Открыть экран и очистить весь стек (напр. после logout — LoginScreen).
  static Future<T?> pushAndRemoveUntil<T>(
    BuildContext context,
    Widget page, {
    bool fullscreen = false,
    bool keepRoot = false,
  }) {
    final route = MaterialPageRoute<T>(builder: (_) => page);
    // keepRoot=true — оставить главный экран (MainShell) под LoginScreen,
    // чтобы «назад» не давал чёрный экран.
    final predicate = keepRoot
        ? (Route<dynamic> r) => r.isFirst
        : (Route<dynamic> r) => false;
    final rootNav = appNavigatorKey.currentState;
    if (rootNav != null) {
      return rootNav.pushAndRemoveUntil<T>(route, predicate);
    }
    return Navigator.of(context).pushAndRemoveUntil<T>(route, predicate);
  }

  /// Переключить вкладку и сбросить её стек до корня.
  static void popToRootAndSwitchTab(BuildContext context, int tabIndex) {
    final state = _MainShellState._instance;
    if (state != null) {
      final nav = state._navigatorKeys[state._currentIndex].currentState;
      try {
        nav?.popUntil((route) => route.isFirst);
      } on Exception catch (_) {}
    }

    // Переключаем вкладку через notifier.
    tabNotifier.value = tabIndex;
  }

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  static const _logTag = 'MainShell';
  late AuthProvider _authProvider;

  /// 🔥 Ссылка на текущий инстанс MainShell — используется в статических
  /// методах для пуша в навигатор активной вкладки.
  static _MainShellState? _instance;

  int _currentIndex = 0;
  bool _isInitialAuth = true;

  final List<GlobalKey<NavigatorState>> _navigatorKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];

  bool _initialLoadDone = false;
  final Set<int> _visitedTabs = {0};

  final Key _homeKey = const ValueKey('home_tab');
  final Key _cartKey = const ValueKey('cart_tab');
  final Key _profileKey = const ValueKey('profile_tab');

  void _onAvailabilityChanged({
    required bool isAvailable,
    required bool isBlocking,
  }) {
    if (!mounted) return;
    if (isAvailable) {
      // Не делаем full reload при первом старте (иначе дубль с _loadAllData)
      if (_initialLoadDone) _fullReload();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        NetworkErrorBanner.show(
          context,
          isBlocking: isBlocking,
          onRetry: _fullReload,
        );
      });
    }
  }

  @override
  void initState() {
    super.initState();
    precacheMainMenuIcons(context);

    _instance = this;

    WidgetsBinding.instance.addObserver(this);

    ApiService.addAvailabilityListener(_onAvailabilityChanged);

    // Подписка на глобальный tabNotifier — переключение вкладок
    // из DeepLinkHandler / push-уведомлений.
    _authProvider = context.read<AuthProvider>();
    MainShell.tabNotifier.addListener(_onExternalTabChange);

    // Слушатель push-уведомлений — отдаёт ссылку в DeepLinkHandler.
    PushService.onNotificationTap = (link) =>
        handleMainShellLink(link, isMounted: mounted);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Устанавливаем слушателя deep links — доставит всё,
      // что накопилось в очереди (cold start).
      DeepLinkService.instance.setListener((uri) {
        handleMainShellLink(uri.toString(), isMounted: mounted);
      });

      // Проигрываем отложенные ссылки из DeepLinkHandler.
      DeepLinkHandler.flushDeferred();

      _initApp();
      ConnectivityService().init(context);
      PushService.processPendingLink(context);

      // Проверка оценки приложения (через 3–7 дней после заказа).
      maybeRequestMainShellReview(context);

      // Pop-up баннер приложения (один за запуск, не повторять).
      // Показывается после первого кадра, поверх Home.
      AppPopupService.showIfNeeded(context);
    });
  }

  @override
  void dispose() {
    if (_instance == this) _instance = null;
    WidgetsBinding.instance.removeObserver(this);
    MainShell.tabNotifier.removeListener(_onExternalTabChange);
    _authProvider.removeListener(_onAuthChanged);
    DeepLinkService.instance.clearListener();
    ConnectivityService().dispose();
    ApiService.removeAvailabilityListener(_onAvailabilityChanged);
    ApiService.stopHealthCheck();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkMainShellPushPermissionAfterSettings();
      syncMainShellCartOnResume(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        PushService.processPendingLink(context);
      });
    }
  }

  /// Реакция на внешнее переключение вкладок.
  void _onExternalTabChange() {
    if (!mounted) return;
    final newIndex = MainShell.tabNotifier.value;
    if (newIndex == _currentIndex) return;
    _onTabChanged(newIndex);
  }

  Future<void> _initApp() async {
    context.read<MenuProvider>()
      ..onOpenCart = (() => _onTabChanged(2))
      ..onOpenProfile = (() => _onTabChanged(3))
      ..onGoHome = (() => _onTabChanged(0))
      ..onOpenNotifications = () {
        if (mounted) _openNotificationsWithCallback();
      };

    context.read<AuthProvider>().addListener(_onAuthChanged);
    // A-3 (Flutter): listenToAuth — в main.dart (единая точка, до runApp).

    try {
      final isAvailable = ApiService.isAvailable;

      if (!mounted) return;

      if (!isAvailable) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          NetworkErrorBanner.show(
            context,
            isBlocking: true,
            onRetry: _fullReload,
          );
        });
        setState(() => _isInitialAuth = false);
        return;
      }

      // Параллельная инициализация — все операции одновременно
      await Future.wait([
        _safeRun(ApiService.loadCookies, tag: 'loadCookies'),
        _safeRun(
          () => context.read<AuthProvider>().checkAuth(),
          tag: 'checkAuth',
        ),
        _safeRun(
          () => context.read<CartProvider>().loadCartCount(),
          tag: 'loadCartCount',
        ),
      ]);

      if (!mounted) return;

      // Recommendations грузим в фоне — не блокирует первый экран
      unawaited(_loadAllData());

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        checkAndShowMainShellPushDialog(context);

        Future<void>.delayed(const Duration(seconds: 5), () {
          if (mounted) checkMainShellAppVersion(context);
        });
      });
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, '_initApp error', e, st);

      if (!mounted) return;

      final isBlocking = ApiService.isBlockingError(e);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        NetworkErrorBanner.show(
          context,
          isBlocking: isBlocking,
          onRetry: _fullReload,
        );
      });

      unawaited(_safeRun(() => context.read<AuthProvider>().checkAuth()));
      unawaited(_safeRun(() => context.read<CartProvider>().loadCartCount()));

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        checkAndShowMainShellPushDialog(context);
      });
    }
  }

  Future<void> _safeRun(Future<void> Function() task, {String? tag}) async {
    try {
      await task();
    } on Exception catch (e) {
      AppLogger.warning(_logTag, tag ?? 'safeRun failed', e);
    }
  }

  Future<void> _loadAllData() async {
    // Ждём 500ms, чтобы первый кадр отрисовался без нагрузки сети
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await _safeRun(
      () => context.read<HomeRecommendationProvider>().loadRecommendations(),
      tag: 'loadRecommendations',
    );
    _initialLoadDone = true;
  }

  Future<void> _fullReload() async {
    if (!mounted) return;
    setState(() => _isInitialAuth = true);

    ApiService.clearCache();

    await Future.wait([
      _safeRun(
        () => context.read<AuthProvider>().checkAuth(),
        tag: 'reload:checkAuth',
      ),
      _safeRun(
        () => context.read<CartProvider>().loadFullCart(),
        tag: 'reload:loadFullCart',
      ),
      _safeRun(
        () => context.read<MenuProvider>().loadMenu(),
        tag: 'reload:loadMenu',
      ),
      _safeRun(
        () => context.read<HomeRecommendationProvider>().refresh(),
        tag: 'reload:refreshRecommendations',
      ),
    ]);

    if (!mounted) return;
    setState(() => _isInitialAuth = false);
  }

  Future<void> _openNotificationsWithCallback() async {
    await _navigatorKeys[_currentIndex].currentState?.push(
      MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
    );
    if (mounted) {
      unawaited(context.read<NotificationProvider>().loadUnreadCount());
    }
  }

  void _onAuthChanged() {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    if (!auth.isLoading && auth.isLoggedIn) {
      _reloadProfileData();
      if (!_isInitialAuth) {
        _onTabChanged(3);
      }
      _isInitialAuth = false;
    }
  }

  Future<void> _reloadProfileData() async {
    await Future.wait([
      _safeRun(
        () => context.read<RateableProvider>().loadRateable(),
        tag: 'reloadProfile:rateable',
      ),
    ]);
  }

  void _onTabChanged(int index) {
    _visitedTabs.add(index);
    if (!mounted) return;

    final menu = context.read<MenuProvider>();
    final catalog = context.read<CatalogProvider>();

    if (index == _currentIndex && index != 1) {
      _navigatorKeys[index].currentState?.popUntil((route) => route.isFirst);
      // Повторный тап на «Профиль» — тоже refresh
      if (index == 3) {
        context.read<ProfileRefreshProvider>().requestRefresh();
      }
    }

    if (index != _currentIndex) {
      setState(() => _currentIndex = index);
      if (MainShell.tabNotifier.value != index) {
        MainShell.tabNotifier.value = index;
      }
    }

    switch (index) {
      case 0:
        menu.close();
        if (catalog.categoryId != null || catalog.brand != null) {
          catalog.resetFilters();
        }
      case 1:
        // 🔥 Загружаем меню только если данных нет (или устарело)
        if (menu.data == null) {
          menu.loadMenu();
        }
      case 2:
        menu.close();
        final cart = context.read<CartProvider>();
        if (!cart.isFullyLoaded && cart.items.isNotEmpty) {
          cart.loadFullCart();
        }
      case 3:
        menu.close();
        // Профиль: запрашиваем перезагрузку статистики
        // (для активации карты / pull-to-refresh / возврата на вкладку)
        context.read<ProfileRefreshProvider>().requestRefresh();
    }
  }

  Widget _buildTabPage(int index) {
    switch (index) {
      case 0:
        return HomeScreen(key: _homeKey);
      case 1:
        return const MainShellMenuTab();
      case 2:
        return CartScreen(key: _cartKey);
      case 3:
        return ProfileScreen(key: _profileKey);
      default:
        return const HomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    if (_currentIndex == 0) {
      maybeShowMainShellCityHint(context, currentIndex: _currentIndex);
    }
    return MainShellBody(
      currentIndex: _currentIndex,
      visitedTabs: _visitedTabs,
      navigatorKeys: _navigatorKeys,
      cartCount: cart.totalCount,
      onTabChanged: _onTabChanged,
      buildTabPage: _buildTabPage,
    );
  }
}
