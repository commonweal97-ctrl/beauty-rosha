// lib/app/app_providers.dart
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/core/video_focus_controller.dart';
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
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

/// Собирает список провайдеров корневого [MultiProvider] с гидратацией
/// из `initPayload` (app-init) и заранее созданными провайдерами.
List<ChangeNotifierProvider<ChangeNotifier>> buildAppProviders({
  required Map<String, dynamic>? initPayload,
  required AuthProvider authProvider,
  required CartProvider cartProvider,
  required CurrencyProvider currencyProvider,
  required HomeRecommendationProvider homeRecommendationProvider,
  required UserProvider userProvider,
}) {
  return [
    ChangeNotifierProvider(create: (_) => VideoFocusController()),
    ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ChangeNotifierProvider.value(value: authProvider),
    ChangeNotifierProvider.value(value: cartProvider),
    ChangeNotifierProvider(create: (_) => CatalogProvider()),
    ChangeNotifierProvider(create: (_) => SearchProvider()),
    ChangeNotifierProvider.value(value: currencyProvider),
    ChangeNotifierProvider.value(value: homeRecommendationProvider),
    ChangeNotifierProvider(create: (_) => ProfileRecommendationProvider()),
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
            provider.setInitialCount(data['favorite_brands_count'] as int);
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
          if (data['banners'] is List && (data['banners'] as List).isNotEmpty) {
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
          if (data['menu'] is List && (data['menu'] as List).isNotEmpty) {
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
            provider.setUnreadCount(data['unread_notifications'] as int);
          }
        }
        return provider;
      },
    ),
    ChangeNotifierProvider(create: (_) => SupportBadgeProvider()..load()),
    ChangeNotifierProvider(create: (_) => ProfileRefreshProvider()),
    ChangeNotifierProvider(create: (_) => CheckoutProvider()),
    ChangeNotifierProvider.value(value: userProvider),
    ChangeNotifierProvider(create: (_) => OrderRefreshProvider()),
    ChangeNotifierProvider(create: (_) => RateableProvider()),
  ];
}
