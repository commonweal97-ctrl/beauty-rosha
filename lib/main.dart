// lib/main.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'core/app_logger.dart';
import 'core/navigation.dart';
import 'core/route_observer.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/search_provider.dart';
import 'providers/currency_provider.dart';
import 'providers/recommendation_provider.dart';
import 'providers/city_provider.dart';
import 'providers/wishlist_provider.dart';
import 'providers/waitlist_provider.dart';
import 'providers/favorite_brands_provider.dart';
import 'providers/banner_provider.dart';
import 'providers/menu_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/support_badge_provider.dart';
import 'providers/profile_refresh_provider.dart';
import 'providers/checkout_provider.dart';
import 'providers/user_provider.dart';
import 'providers/order_refresh_provider.dart';
import 'providers/rateable_provider.dart';
import 'providers/bonus_provider.dart';
import 'providers/theme_provider.dart';
import 'services/api_service.dart';
import 'services/flutter_error_service.dart';
import 'services/rum_service.dart';
import 'services/image_memory_cache.dart';
import 'services/cdn_service.dart';
import 'services/deep_link_handler.dart';
import 'services/deep_link_service.dart';
import 'services/image_error_handler.dart';
import 'services/push_service.dart';
import 'services/smart_image_loader.dart';
import 'screens/main_shell.dart';
import 'core/app_theme.dart';
import 'config/api_config.dart';

const _logTag = 'main';

/// Глобальный ключ навигатора.
/// Используется для deep links, push-уведомлений и любых переходов
/// вне widget tree.

void main() async {
  // 🔥 Очищаем RAM-кэш (чтобы убрать старые AVIF)
  try {
    ImageMemoryCache().clear();
  } catch (_) {}
  WidgetsFlutterBinding.ensureInitialized();

  final appStartTime = DateTime.now();
  AppLogger.info(_logTag, 'Старт приложения');

  ImageErrorHandler.init();

  // Firebase — ОТЛОЖЕН до после runApp (не нужен для первого кадра)
  AppLogger.info(_logTag, '[TIMING] Firebase отложен');

  // FCM токен — после runApp (см. ниже)

  SmartImageLoader();

  if (!kDebugMode) {
    FlutterError.onError = (errorDetails) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
      Sentry.captureException(
        errorDetails.exception,
        stackTrace: errorDetails.stack,
      );
      FlutterErrorService.report(
        errorDetails.exception,
        errorDetails.stack,
        reason: errorDetails.context?.toString(),
      );
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      Sentry.captureException(error, stackTrace: stack);
      FlutterErrorService.report(error, stack, reason: 'uncaught');
      return true;
    };
  }

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await ApiService.init();
  CdnService.init();

  AppLogger.info(
    _logTag,
    '[TIMING] ApiService.init: ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
  );
  debugPrint(
    '[TIMING] T1 после ApiService.init: ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
  );

  AppLogger.info(
    _logTag,
    '[TIMING] перед appInit: ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
  );
  debugPrint(
    '[TIMING] T1.5 после AppLogger перед appInit: ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
  );

  // Не блокируем UI на appInit. Запускаем его в фоне, а runApp
  // вызываем сразу. UI сам дозапросит данные, если init не успел.
  final initCompleter = Completer<Map<String, dynamic>?>();
  debugPrint(
    '[TIMING] T1.6 после Completer: ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
  );

  unawaited(() async {
    try {
      final result = await ApiService.appInit();
      Map<String, dynamic>? data;
      result
          .onSuccess((response) {
            data = response;
            AppLogger.info(
              _logTag,
              'appInit завершён '
              '(${DateTime.now().difference(appStartTime).inMilliseconds} мс)',
            );
          })
          .onFailure((error) {
            AppLogger.warning(_logTag, 'appInit failed: ${error.message}');
          });
      if (!initCompleter.isCompleted) initCompleter.complete(data);
    } catch (e, st) {
      AppLogger.error(_logTag, 'appInit crashed', e, st);
      if (!initCompleter.isCompleted) initCompleter.complete(null);
    }
  }());
  debugPrint(
    '[TIMING] T1.7 после unawaited(appInit): ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
  );

  // A-3 perf (App Hang): НЕ ждём 1s appInit. 1 микротаск (~0ms) — если
  // appInit уже готов (кэш/быстро) — используем; иначе null → дефолты.
  debugPrint(
    '[TIMING] T2 перед initPayload/Completer: ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
  );
  Map<String, dynamic>? initPayload;
  try {
    initPayload = await initCompleter.future.timeout(Duration.zero);
  } catch (_) {
    initPayload = null;
  }

  debugPrint(
    '[TIMING] T3 после initPayload: ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
  );
  final currencyProvider = CurrencyProvider();

  // 🔥 Prefetch рекомендаций — стартуем ДО runApp, чтобы данные были готовы
  // к моменту открытия главного экрана.
  final homeRecommendationProvider = HomeRecommendationProvider();
  unawaited(homeRecommendationProvider.loadRecommendations());
  debugPrint(
    '[TIMING] T4 после HomeRecommendationProvider+load: ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
  );

  if (initPayload != null &&
      initPayload['success'] == true &&
      initPayload['data'] is Map) {
    final data = initPayload['data'] as Map<String, dynamic>;
    currencyProvider.setFromInit(data['currency'] ?? 'RUB');
    unawaited(currencyProvider.init());
  } else {
    unawaited(currencyProvider.init());
  }

  debugPrint(
    '[TIMING] T5 перед Готово: ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
  );
  AppLogger.info(
    _logTag,
    'Готово к запуску '
    '(${DateTime.now().difference(appStartTime).inMilliseconds} мс)',
  );

  // ⚡ Откладываем тяжёлые сервисы на ПОСЛЕ runApp.
  // ВАЖНО: Firebase → потом Push (Push требует Firebase).
  // DeepLink — независимо, параллельно.
  unawaited(() async {
    // Ждём 2 секунды, чтобы UI успел отрисоваться без нагрузки Firebase
    await Future.delayed(const Duration(milliseconds: 2000));

    // 1. Firebase
    try {
      await Firebase.initializeApp();
      AppLogger.info(
        _logTag,
        '[TIMING] Firebase (после runApp): ${DateTime.now().difference(appStartTime).inMilliseconds}ms',
      );

      // logAppOpen после Firebase
      try {
        FirebaseAnalytics.instance.logAppOpen();
      } catch (_) {}
    } catch (e) {
      AppLogger.warning(_logTag, 'Firebase init failed', e);
      return; // без Firebase Push не инициализируем
    }

    // 2. FCM token (10 сек — Firebase на 1-й загрузке медленный)
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken().timeout(
        const Duration(seconds: 10),
      );
      if (fcmToken != null) {
        AppLogger.info(_logTag, 'FCM token: $fcmToken');
      } else {
        AppLogger.warning(_logTag, 'FCM token: null (APNs не готов)');
      }
    } on TimeoutException {
      AppLogger.warning(_logTag, 'getToken: timeout 10s');
    } catch (e) {
      AppLogger.warning(_logTag, 'getToken failed', e);
    }

    // 3. Push (после Firebase)
    try {
      await PushService().init();
      AppLogger.info(_logTag, 'PushService initialized');
    } catch (e) {
      AppLogger.warning(_logTag, 'Push init failed', e);
    }
  }());

  // DeepLink — параллельно Firebase (не зависит)
  unawaited(() async {
    await Future.delayed(const Duration(milliseconds: 500));
    try {
      await DeepLinkService.instance.init();
    } catch (e) {
      AppLogger.warning(_logTag, 'DeepLink init failed', e);
    }
  }());

  // logAppOpen убран отсюда — вызывается после Firebase.initializeApp()
  // A-3 (Flutter): единая точка — CartProvider слушает AuthProvider
  // (login → notifyListeners → sync guest cart). Не ручной sync.
  final authProvider = AuthProvider();
  final cartProvider = CartProvider();
  cartProvider.listenToAuth(authProvider);
  // 🔥 Гидратация UserProvider из кэша ДО runApp —
  // телефон в ЛК/Настройках не мигает (запрос /api/user/info идёт в фоне).
  final userProvider = UserProvider();
  // A-3 perf: гидратация не блокирует первый кадр (ЛК мигнёт, если есть кэш)
  unawaited(userProvider.hydrateFromCache());

  await SentryFlutter.init(
    (options) {
      options.dsn = const String.fromEnvironment(
        'SENTRY_DSN',
        defaultValue:
            'https://53ce141ce907cb995cc23d7918d3568a@o4511863262019584.ingest.de.sentry.io/4511863279583312',
      );
      options.tracesSampleRate = 0.1;
      options.environment = kDebugMode ? 'debug' : 'production';
      options.release = 'beauty_rosha@1.1.76+6210';
    },
    appRunner: () {
      // G-1 RUM: cold start (до runApp, после первого кадра)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final elapsed = DateTime.now().difference(appStartTime).inMilliseconds;
        debugPrint('[RUM] cold_start=${elapsed}ms');
        RumService.reportStartup(coldStartMs: elapsed);
      });
      runApp(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: cartProvider),
            ChangeNotifierProvider(create: (_) => CatalogProvider()),
            ChangeNotifierProvider(create: (_) => SearchProvider()),
            ChangeNotifierProvider.value(value: currencyProvider),
            ChangeNotifierProvider.value(value: homeRecommendationProvider),
            ChangeNotifierProvider(
              create: (_) => ProfileRecommendationProvider(),
            ),
            ChangeNotifierProvider(create: (_) => CartRecommendationProvider()),
            ChangeNotifierProvider(create: (_) => BonusProvider()),
            ChangeNotifierProvider(
              create: (_) {
                final provider = CityProvider();
                if (initPayload != null &&
                    initPayload['success'] == true &&
                    initPayload['data'] is Map) {
                  final data = initPayload['data'] as Map<String, dynamic>;
                  provider.setFromInit(
                    data['city'] ?? ApiConfig.defaultCity,
                    data['country'] ?? 'Россия',
                  );
                }
                return provider;
              },
            ),
            ChangeNotifierProvider(
              create: (_) {
                final provider = WishlistProvider();
                if (initPayload != null &&
                    initPayload['success'] == true &&
                    initPayload['data'] is Map) {
                  final data = initPayload['data'] as Map<String, dynamic>;
                  if (data['wishlist_count'] != null) {
                    provider.setInitialCount(data['wishlist_count'] as int);
                  }
                }
                return provider;
              },
            ),
            ChangeNotifierProvider(
              create: (_) {
                final provider = WaitlistProvider();
                if (initPayload != null &&
                    initPayload['success'] == true &&
                    initPayload['data'] is Map) {
                  final data = initPayload['data'] as Map<String, dynamic>;
                  if (data['waitlist_count'] != null) {
                    provider.setInitialCount(data['waitlist_count'] as int);
                  }
                }
                return provider;
              },
            ),
            ChangeNotifierProvider(
              create: (_) {
                final provider = FavoriteBrandsProvider();
                if (initPayload != null &&
                    initPayload['success'] == true &&
                    initPayload['data'] is Map) {
                  final data = initPayload['data'] as Map<String, dynamic>;
                  if (data['favorite_brands_count'] != null) {
                    provider.setInitialCount(
                      data['favorite_brands_count'] as int,
                    );
                  }
                }
                return provider;
              },
            ),
            ChangeNotifierProvider(
              create: (_) {
                final provider = BannerProvider();
                if (initPayload != null &&
                    initPayload['success'] == true &&
                    initPayload['data'] is Map) {
                  final data = initPayload['data'] as Map<String, dynamic>;
                  if (data['banners'] is List &&
                      (data['banners'] as List).isNotEmpty) {
                    provider.setFromInit(
                      List<Map<String, dynamic>>.from(data['banners']),
                    );
                  }
                }
                return provider;
              },
            ),
            ChangeNotifierProvider(
              create: (_) {
                final provider = MenuProvider();
                if (initPayload != null &&
                    initPayload['success'] == true &&
                    initPayload['data'] is Map) {
                  final data = initPayload['data'] as Map<String, dynamic>;
                  if (data['menu'] is List &&
                      (data['menu'] as List).isNotEmpty) {
                    provider.setFromInit(
                      List<Map<String, dynamic>>.from(data['menu']),
                    );
                  }
                }
                return provider;
              },
            ),
            ChangeNotifierProvider(
              create: (_) {
                final provider = NotificationProvider();
                if (initPayload != null &&
                    initPayload['success'] == true &&
                    initPayload['data'] is Map) {
                  final data = initPayload['data'] as Map<String, dynamic>;
                  if (data['unread_notifications'] != null) {
                    provider.setUnreadCount(
                      data['unread_notifications'] as int,
                    );
                  }
                }
                return provider;
              },
            ),
            ChangeNotifierProvider(
              create: (_) => SupportBadgeProvider()..load(),
            ),
            ChangeNotifierProvider(create: (_) => ProfileRefreshProvider()),
            ChangeNotifierProvider(create: (_) => CheckoutProvider()),
            ChangeNotifierProvider.value(value: userProvider),
            ChangeNotifierProvider(create: (_) => OrderRefreshProvider()),
            ChangeNotifierProvider(create: (_) => RateableProvider()),
          ],
          child: const BeautyRoshaApp(),
        ),
      );
    },
  );

  // FirebaseAnalytics.logAppOpen вызывается в deferred-блоке после Firebase.init
  // (см. ниже)
}

class BeautyRoshaApp extends StatefulWidget {
  const BeautyRoshaApp({super.key});

  @override
  State<BeautyRoshaApp> createState() => _BeautyRoshaAppState();
}

class _BeautyRoshaAppState extends State<BeautyRoshaApp> {
  @override
  void initState() {
    super.initState();
    _markAppInstalled();
  }

  Future<void> _markAppInstalled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyMarked = prefs.getBool('app_installed_marked') ?? false;
      if (alreadyMarked) return;

      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;

      final authProvider = context.read<AuthProvider>();
      if (!authProvider.isLoggedIn) return;

      final result = await ApiService.post('/api/user/mark-app-installed', {});

      if (result.isFailure) {
        AppLogger.warning(
          _logTag,
          'mark-app-installed failed: ${result.errorOrNull?.message}',
        );
        return;
      }

      await prefs.setBool('app_installed_marked', true);
    } catch (e, st) {
      AppLogger.error(_logTag, 'markAppInstalled failed', e, st);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Б-Роща',
      debugShowCheckedModeBanner: false,
      navigatorKey: appNavigatorKey,
      navigatorObservers: [routeObserver],

      // Глобальный system overlay — статус-бар и нижняя навигация
      // меняют цвет в зависимости от темы
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
          child: child!,
        );
      },

      // Flutter-движок iOS/Android может передать URL напрямую в
      // навигатор (например, `beautyrosha://product/foo` превращается
      // в `RouteSettings("/foo")`). Перехватываем и отдаём в
      // DeepLinkHandler, чтобы избежать "Could not find a generator".
      onGenerateRoute: _handleEngineRoute,

      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: context.watch<ThemeProvider>().mode,
      home: const MainShell(),
    );
  }

  /// Перехватывает URL-ы, которые Flutter-движок передаёт напрямую.
  /// Например, `beautyrosha://product/foo` приходит как `RouteSettings("/foo")`
  /// без префикса `product`. Восстанавливаем правильный URL и передаём
  /// в DeepLinkHandler. Возвращаем заглушку, чтобы Flutter не падал с
  /// "Could not find a generator for route".
  static Route<dynamic>? _handleEngineRoute(RouteSettings settings) {
    final name = settings.name ?? '';
    AppLogger.info('EngineRoute', 'name=$name');
    if (name.isEmpty || name == '/') return null;

    // Web-auth: Flutter engine передаёт /?token=... (без /auth)
    // Обрабатываем как /auth — deep link уже обработан DeepLinkService,
    // не пушим лишний экран.
    if (name.startsWith('/?token=') || name.startsWith('/?token')) {
      final token = name.substring('/?token='.length);
      if (token.isNotEmpty) {
        Future.microtask(
          () => DeepLinkHandler.handleUri(
            Uri.parse('${ApiConfig.baseUrl}/auth?token=$token'),
          ),
        );
      }
      return MaterialPageRoute(builder: (_) => const SizedBox.shrink());
    }

    final isKnownPrefix =
        name.startsWith('/product/') ||
        name.startsWith('/catalog') ||
        name.startsWith('/cart') ||
        name.startsWith('/profile') ||
        name.startsWith('/search') ||
        name.startsWith('/auth');

    final normalized = isKnownPrefix
        ? '${ApiConfig.baseUrl}$name'
        : '${ApiConfig.baseUrl}/product$name';

    final uri = Uri.parse(normalized);

    Future.microtask(() => DeepLinkHandler.handleUri(uri));

    return MaterialPageRoute(builder: (_) => const SizedBox.shrink());
  }
}
