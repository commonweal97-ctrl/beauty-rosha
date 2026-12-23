// lib/main.dart
import 'dart:async';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/app_theme.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/navigation.dart';
import 'package:beauty_rosha/core/route_observer.dart';
import 'package:beauty_rosha/core/video_focus_controller.dart';
import 'package:beauty_rosha/core/video_focus_scope.dart';
import 'package:beauty_rosha/providers/auth_provider.dart';
import 'package:beauty_rosha/providers/banner_provider.dart';
import 'package:beauty_rosha/providers/bonus_provider.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/providers/checkout_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/providers/currency_provider.dart';
import 'package:beauty_rosha/providers/favorite_brands_provider.dart';
import 'package:beauty_rosha/providers/menu_provider.dart';
import 'package:beauty_rosha/providers/notification_provider.dart';
import 'package:beauty_rosha/providers/order_refresh_provider.dart';
import 'package:beauty_rosha/providers/profile_refresh_provider.dart';
import 'package:beauty_rosha/providers/rateable_provider.dart';
import 'package:beauty_rosha/providers/recommendation_provider.dart';
import 'package:beauty_rosha/providers/search_provider.dart';
import 'package:beauty_rosha/providers/support_badge_provider.dart';
import 'package:beauty_rosha/providers/theme_provider.dart';
import 'package:beauty_rosha/providers/user_provider.dart';
import 'package:beauty_rosha/providers/waitlist_provider.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/screens/main_shell.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/cdn_service.dart';
import 'package:beauty_rosha/services/deep_link_handler.dart';
import 'package:beauty_rosha/services/deep_link_service.dart';
import 'package:beauty_rosha/services/flutter_error_service.dart';
import 'package:beauty_rosha/services/image_error_handler.dart';
import 'package:beauty_rosha/services/image_memory_cache.dart';
import 'package:beauty_rosha/services/push_service.dart';
import 'package:beauty_rosha/services/rum_service.dart';
import 'package:beauty_rosha/services/sentry_filter.dart';
import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _logTag = 'main';

/// Глобальный ключ навигатора.
/// Используется для deep links, push-уведомлений и любых переходов
/// вне widget tree.

String _timing(String label, DateTime appStartTime) {
  final ms = DateTime.now().difference(appStartTime).inMilliseconds;
  return '[TIMING] $label: ${ms}ms';
}

void main() async {
  // 🔥 Очищаем RAM-кэш (чтобы убрать старые AVIF)
  try {
    ImageMemoryCache().clear();
  } on Exception catch (_) {}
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

  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  unawaited(
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]),
  );

  await ApiService.init();
  unawaited(CdnService.init());

  AppLogger.info(_logTag, _timing('ApiService.init', appStartTime));
  AppLogger.info(_logTag, _timing('перед appInit', appStartTime));
  // Не блокируем UI на appInit. Запускаем его в фоне, а runApp
  // вызываем сразу. UI сам дозапросит данные, если init не успел.
  final initCompleter = Completer<Map<String, dynamic>?>();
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
    } on Exception catch (e, st) {
      AppLogger.error(_logTag, 'appInit crashed', e, st);
      if (!initCompleter.isCompleted) initCompleter.complete(null);
    }
  }());
  // A-3 perf (App Hang): НЕ ждём 1s appInit. 1 микротаск (~0ms) — если
  // appInit уже готов (кэш/быстро) — используем; иначе null → дефолты.
  Map<String, dynamic>? initPayload;
  try {
    initPayload = await initCompleter.future.timeout(Duration.zero);
  } on Exception catch (_) {
    initPayload = null;
  }

  final currencyProvider = CurrencyProvider();

  // 🔥 Prefetch рекомендаций — стартуем ДО runApp, чтобы данные были готовы
  // к моменту открытия главного экрана.
  final homeRecommendationProvider = HomeRecommendationProvider();
  unawaited(homeRecommendationProvider.loadRecommendations());
  if (initPayload != null &&
      initPayload['success'] == true &&
      initPayload['data'] is Map) {
    final data = initPayload['data'] as Map<String, dynamic>;
    currencyProvider.currency = asString(data['currency']) ?? 'RUB';
    unawaited(currencyProvider.init());
  } else {
    unawaited(currencyProvider.init());
  }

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
    await Future<void>.delayed(const Duration(milliseconds: 2000));

    // 1. Firebase
    try {
      await Firebase.initializeApp();
      AppLogger.info(_logTag, _timing('Firebase (после runApp)', appStartTime));

      // logAppOpen после Firebase
      try {
        unawaited(FirebaseAnalytics.instance.logAppOpen());
      } on Exception catch (_) {}
    } on Exception catch (e) {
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
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'getToken failed', e);
    }

    // 3. Push (после Firebase)
    try {
      await PushService().init();
      AppLogger.info(_logTag, 'PushService initialized');
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'Push init failed', e);
    }
  }());

  // DeepLink — параллельно Firebase (не зависит)
  unawaited(() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    try {
      await DeepLinkService.instance.init();
    } on Exception catch (e) {
      AppLogger.warning(_logTag, 'DeepLink init failed', e);
    }
  }());

  // logAppOpen убран отсюда — вызывается после Firebase.initializeApp()
  // A-3 (Flutter): единая точка — CartProvider слушает AuthProvider
  // (login → notifyListeners → sync guest cart). Не ручной sync.
  final authProvider = AuthProvider();
  final cartProvider = CartProvider();
  // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
  cartProvider.listenToAuth(authProvider);
  // 🔥 Гидратация UserProvider из кэша ДО runApp —
  // телефон в ЛК/Настройках не мигает (запрос /api/user/info идёт в фоне).
  final userProvider = UserProvider();
  // A-3 perf: гидратация не блокирует первый кадр (ЛК мигнёт, если есть кэш)
  unawaited(userProvider.hydrateFromCache());

  // SSOT: версия релиза для Sentry — из pubspec (PackageInfo), не хардкод.
  var appVersion = '1.1.77';
  var appBuild = '6211';
  try {
    final pi = await PackageInfo.fromPlatform();
    appVersion = pi.version;
    appBuild = pi.buildNumber;
  } on Exception catch (_) {
    // fallback — если PackageInfo недоступен (тесты/платформа)
  }

  await SentryFlutter.init(
    (options) {
      // Только release: в debug/тестах DSN пустой → Sentry не шлёт (шум с Mac/эмулятора).
      options.dsn = kReleaseMode
          ? const String.fromEnvironment(
              'SENTRY_DSN',
              defaultValue:
                  'https://53ce141ce907cb995cc23d7918d3568a@o4511863262019584.ingest.de.sentry.io/4511863279583312',
            )
          : '';
      // ignore: cascade_invocations (ложный: 1 receiver / поле-лямбда / if между)
      options.tracesSampleRate = 0.1;
      options.environment = kDebugMode ? 'debug' : 'production';
      options.release = 'beauty_rosha@$appVersion+$appBuild';
      options.beforeSend = (event, hint) {
        if (isNetworkNoise(event)) return null;
        return event;
      };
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
            ChangeNotifierProvider(create: (_) => VideoFocusController()),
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
                    asString(data['city']) ?? ApiConfig.defaultCity,
                    asString(data['country']) ?? 'Россия',
                  );
                }
                // SSOT: region (Брянский район) — только из prefs (app-init его
                // не отдаёт). loadCity подхватывает guest_region → estimate
                // уходит с регионом → Брянск вместо Хабаровска.
                Future<void>.microtask(provider.loadCity);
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
                      asList<Map<String, dynamic>>(data['banners']) ?? [],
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
                      asList<Map<String, dynamic>>(data['menu']) ?? [],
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

  // FirebaseAnalytics.logAppOpen — в deferred-блоке после Firebase.init
  // (см. ниже)
}

/// Корневой виджет приложения (провайдеры + MaterialApp).
class BeautyRoshaApp extends StatefulWidget {
  /// Создаёт [BeautyRoshaApp].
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

      await Future<void>.delayed(const Duration(seconds: 2));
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
    } on Exception catch (e, st) {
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
        final mq = MediaQuery.of(context);
        final clampedChild = MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(
              minScaleFactor: 1,
              maxScaleFactor: 1.2,
            ),
          ),
          child: child!,
        );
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
          child: VideoFocusScope(
            controller: context.read<VideoFocusController>(),
            child: NotificationListener<ScrollNotification>(
              onNotification: (_) {
                context.read<VideoFocusController>().onScroll();
                return false;
              },
              child: clampedChild,
            ),
          ),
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
      return MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink());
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

    return MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink());
  }
}
