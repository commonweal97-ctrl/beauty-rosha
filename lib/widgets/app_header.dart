// lib/widgets/app_header.dart
import 'dart:async';
import 'dart:ui';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/screens/auth/login_screen.dart';
import 'package:beauty_rosha/screens/catalog/catalog_screen.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/screens/notifications/notifications_screen.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/app_header/app_header_search_bar.dart';
import 'package:beauty_rosha/widgets/app_header/app_header_top_row.dart';
import 'package:beauty_rosha/widgets/bonus_history_popup.dart';
import 'package:beauty_rosha/widgets/city_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Верхний хедер (город, логотип, уведомления, корзина).
class AppHeader extends StatefulWidget {
  /// Создаёт хедер.
  const AppHeader({super.key, this.scrollOffset = 0, this.cityKey});

  /// Смещение скролла (для sticky).
  final double scrollOffset;

  /// Внешний ключ на блок города (для spotlight CityHintAnimation).
  /// Если null — используется локальный (внутренний) ключ.
  final GlobalKey? cityKey;

  @override
  State<AppHeader> createState() => _AppHeaderState();

  /// Rect блока города на экране (для spotlight) —
  /// берётся из текущего AppHeader (через GlobalKey, переданный снаружи).
  static Rect? get cityRect {
    late final ctx = _currentCityKey?.currentContext;
    if (ctx == null) return null;
    late final box = ctx.findRenderObject();
    if (box is! RenderBox) return null;
    late final topLeft = box.localToGlobal(Offset.zero);
    return topLeft & box.size;
  }

  /// Текущий ключ (обновляется в _AppHeaderState для spotlight).
  static GlobalKey? _currentCityKey;
}

class _AppHeaderState extends State<AppHeader> with TickerProviderStateMixin {
  late final GlobalKey _localCityKey = GlobalKey();
  GlobalKey get _cityKey => widget.cityKey ?? _localCityKey;

  bool _isInitialized = false;
  bool? _lastAuthState;

  // Анимация бонусов
  late AnimationController _bonusAnimController;
  late Animation<double> _bonusAnimation;
  int _displayBonus = 0;
  bool _bonusAnimationStarted = false;

  @override
  void initState() {
    super.initState();
    AppHeader._currentCityKey = _cityKey;

    _bonusAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _bonusAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _bonusAnimController, curve: Curves.easeOutCubic),
    );

    _loadUnreadCount();
    _loadBonusBalance();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInitialized) {
      _loadUnreadCount();
    }

    final auth = context.read<AuthProvider>();
    if (_lastAuthState != null && _lastAuthState != auth.isLoggedIn) {
      _bonusAnimationStarted = false;
      _loadBonusBalance();
    }
    _lastAuthState = auth.isLoggedIn;
  }

  Future<void> _loadUnreadCount() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;

    await context.read<NotificationProvider>().loadUnreadCount();
    _isInitialized = true;
  }

  Future<void> _loadBonusBalance() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) return;

    await ApiService.loadCookies();
    if (!mounted) return;
    await context.read<BonusProvider>().loadBalance(forceRefresh: true);
    if (!mounted) return;

    if (!_bonusAnimationStarted) {
      _bonusAnimationStarted = true;
      _displayBonus = 0;

      final targetBalance = context.read<BonusProvider>().balance;

      _bonusAnimController.forward(from: 0);

      _bonusAnimation.addListener(() {
        if (mounted) {
          setState(() {
            _displayBonus = (targetBalance * _bonusAnimation.value).round();
          });
        }
      });
    }
  }

  double get _progress => (widget.scrollOffset / 100).clamp(0.0, 1.0);

  void _openCityPicker() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) => CityPicker(
        onSelect: (city, country) {
          context.read<CityProvider>().setCity(city, country);
        },
      ),
    );
  }

  void _openBonusHistory() {
    BonusHistoryPopup.show(context);
  }

  void _openSearch() {
    Navigator.push(
      context,
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) => MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => CatalogProvider()),
            ChangeNotifierProvider(create: (_) => SearchProvider()),
          ],
          child: const CatalogScreen(initialSearch: true),
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Ozon-fix: плавное появление (снизу вверх + fade, как WB).
          const begin = Offset(0, 0.05);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;
          final tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));
          final offsetAnimation = animation.drive(tween);
          final fadeAnimation = animation.drive(
            Tween<double>(begin: 0, end: 1),
          );
          return SlideTransition(
            position: offsetAnimation,
            child: FadeTransition(opacity: fadeAnimation, child: child),
          );
        },
      ),
    );
  }

  Future<void> _openNotifications() async {
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    if (!auth.isLoggedIn) {
      unawaited(MainShell.push<void>(context, const LoginScreen()));
      return;
    }

    final navigator = Navigator.of(context, rootNavigator: true);

    await navigator.push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const NotificationsScreen(),
        transitionDuration: const Duration(milliseconds: 350),
        transitionsBuilder: (_, animation, _, child) {
          const begin = Offset(1, 0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;

          final tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));
          final offsetAnimation = animation.drive(tween);

          return SlideTransition(position: offsetAnimation, child: child);
        },
        settings: const RouteSettings(name: '/notifications'),
        fullscreenDialog: true,
      ),
    );
  }

  @override
  void dispose() {
    _bonusAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _progress;
    final city = context.watch<CityProvider>().city;
    final isLoggedIn = context.watch<AuthProvider>().isLoggedIn;

    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: p > 0.5 && !isDarkTheme
            ? Brightness.dark
            : Brightness.light,
        statusBarBrightness: p > 0.5 && !isDarkTheme
            ? Brightness.light
            : Brightness.dark,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(
                    context.colors.error,
                    context.colors.surface.withValues(alpha: 0.9),
                    p,
                  )!,
                  Color.lerp(
                    context.colors.brand,
                    context.colors.surface.withValues(alpha: 0.9),
                    p,
                  )!,
                  Color.lerp(
                    context.colors.brandDark,
                    context.colors.surface.withValues(alpha: 0.9),
                    p,
                  )!,
                ],
              ),
              border: Border.all(
                color: Color.lerp(
                  context.colors.brand.withValues(alpha: 0.4),
                  context.colors.border,
                  p,
                )!,
              ),
              boxShadow: [
                BoxShadow(
                  color: Color.lerp(
                    context.colors.brand.withValues(alpha: 0.15),
                    Colors.black.withValues(alpha: 0.25),
                    p,
                  )!,
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeInOut,
                    height: p < 0.5 ? 32 : 0,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 300),
                      opacity: p < 0.5 ? 1.0 - p * 2 : 0.0,
                      child: AppHeaderTopRow(
                        city: city,
                        cityKey: _cityKey,
                        progress: p,
                        isLoggedIn: isLoggedIn,
                        displayBonus: _displayBonus,
                        onCityTap: _openCityPicker,
                        onBonusHistoryTap: _openBonusHistory,
                        onNotificationsTap: _openNotifications,
                      ),
                    ),
                  ),
                  AppHeaderSearchBar(progress: p, onTap: _openSearch),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
