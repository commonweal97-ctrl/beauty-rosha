import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/mobile_menu_data.dart';
import 'package:beauty_rosha/providers/catalog_provider.dart';
import 'package:beauty_rosha/screens/catalog/catalog_screen.dart';
import 'package:beauty_rosha/screens/service/service_screen.dart';
import 'package:beauty_rosha/services/city_service.dart';
import 'package:beauty_rosha/services/mobile_menu_service.dart';
import 'package:beauty_rosha/widgets/city_picker.dart';
import 'package:beauty_rosha/widgets/mobile_menu/mobile_menu_banners.dart';
import 'package:beauty_rosha/widgets/mobile_menu/mobile_menu_category_grid.dart';
import 'package:beauty_rosha/widgets/mobile_menu/mobile_menu_headers.dart';
import 'package:flutter/services.dart';
// lib/widgets/mobile_menu.dart
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Мобильное меню (категории + баннеры, drawer).
class MobileMenu extends StatefulWidget {
  /// Создаёт меню.
  const MobileMenu({
    required this.menuData,
    super.key,
    this.onClose,
    this.onCategoryTap,
    this.onNotificationsTap,
    this.isIconsPreloading = false,
  });

  /// Закрыть меню.
  final VoidCallback? onClose;

  /// Данные меню.
  final MobileMenuData menuData;

  /// Тап по категории.
  final void Function(int categoryId)? onCategoryTap;

  /// Тап по уведомлениям.
  final VoidCallback? onNotificationsTap;

  /// Предзагрузка иконок.
  final bool isIconsPreloading;

  @override
  State<MobileMenu> createState() => _MobileMenuState();
}

class _MobileMenuState extends State<MobileMenu> {
  String _city = ApiConfig.defaultCity;

  final List<MenuNavItem> _navStack = [];
  List<MenuCategory> _currentCategories = [];
  String _currentTitle = '';
  bool _loadingCategories = false;

  bool _visible = false;

  @override
  void initState() {
    super.initState();
    // 🔥 Плавное появление (fade-in)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
    _loadCity();
    _loadMainCategories();
  }

  Future<void> _loadCity() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCity = prefs.getString('city');
    if (savedCity != null && savedCity.isNotEmpty) {
      setState(() => _city = savedCity);
    } else {
      setState(() => _city = widget.menuData.city);
    }
  }

  void _loadMainCategories() {
    _currentCategories = widget.menuData.categories;
    _currentTitle = '';
  }

  Future<void> _saveCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('city', city);
    setState(() => _city = city);
  }

  void _openCityPicker() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CityPicker(
        onSelect: (city, country) {
          _saveCity(city);
          CityService.saveCity(city, country: country);
        },
      ),
    );
  }

  Future<void> _onCategoryTap(MenuCategory category) async {
    setState(() => _loadingCategories = true);

    final result = await MobileMenuService.getSubcategories(category.id);

    if (mounted && result != null) {
      final subcategories =
          asList<Map<String, dynamic>>(
            result['subcategories'],
          )?.map(MenuCategory.fromJson).toList() ??
          [];

      if (subcategories.isEmpty) {
        setState(() => _loadingCategories = false);
        _navigateToCatalog(category.id);
      } else {
        setState(() {
          _navStack.add(
            MenuNavItem(
              categories: _currentCategories,
              title: _currentTitle,
              parentId: category.id,
              parentName: category.name,
            ),
          );
          _currentCategories = subcategories;
          _currentTitle = category.name;
          _loadingCategories = false;
        });
      }
    } else if (mounted) {
      setState(() => _loadingCategories = false);
    }
  }

  void _goBack() {
    if (_navStack.isNotEmpty) {
      final previous = _navStack.removeLast();
      setState(() {
        _currentCategories = previous.categories;
        _currentTitle = previous.title;
      });
    }
  }

  void _navigateToCatalog(int categoryId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => CatalogProvider(),
          child: CatalogScreen(initialCategoryId: categoryId, fromMenu: true),
        ),
      ),
    );
  }

  Future<void> _openBannerLink(String linkUrl) async {
    if (linkUrl.isEmpty) return;

    final cleanUrl = linkUrl.startsWith('/') ? linkUrl.substring(1) : linkUrl;

    if (cleanUrl == 'service') {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ServiceScreen()));
      return;
    }

    final uri = Uri.tryParse(linkUrl);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  bool get _isOnMainScreen => _navStack.isEmpty;

  @override
  Widget build(BuildContext context) {
    final featuredBanners = widget.menuData.banners
        .where((b) => b.bannerType == 'featured')
        .toList();
    final mediumBanners = widget.menuData.banners
        .where((b) => b.bannerType == 'medium')
        .toList();
    final screenWidth = MediaQuery.of(context).size.width;
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return AnimatedOpacity(
      opacity: _visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness:
              Theme.of(context).brightness == Brightness.dark
              ? Brightness.light
              : Brightness.dark,
          statusBarBrightness: Theme.of(context).brightness == Brightness.dark
              ? Brightness.dark
              : Brightness.light,
        ),
        child: ColoredBox(
          color: context.colors.surface,
          child: Column(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
                child: Container(
                  padding: EdgeInsets.only(top: statusBarHeight, bottom: 4),
                  color: context.colors.surface,
                  child: _isOnMainScreen
                      ? MobileMenuMainHeader(
                          city: _city,
                          unreadNotifications:
                              widget.menuData.unreadNotifications,
                          onCityTap: _openCityPicker,
                          onNotificationsTap: widget.onNotificationsTap,
                        )
                      : MobileMenuSubcategoryHeader(
                          title: _currentTitle,
                          onBack: _goBack,
                        ),
                ),
              ),
              Expanded(
                child: _loadingCategories
                    ? Center(
                        child: CircularProgressIndicator(
                          color: context.colors.brand,
                        ),
                      )
                    : _isOnMainScreen
                    ? _buildMainView(
                        screenWidth,
                        featuredBanners,
                        mediumBanners,
                        bottomPadding,
                      )
                    : _buildCategoriesView(screenWidth, bottomPadding),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainView(
    double screenWidth,
    List<MenuBanner> featuredBanners,
    List<MenuBanner> mediumBanners,
    double bottomPadding,
  ) {
    final categorySize = (screenWidth - 32 - 6) / 3;
    final bottomNavHeight = 80.0 + bottomPadding;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        if (featuredBanners.isNotEmpty) ...[
          MobileMenuFeaturedBanner(
            imageUrl: featuredBanners.first.imageUrl,
            onTap: () => _openBannerLink(featuredBanners.first.linkUrl),
          ),
          const SizedBox(height: 2),
        ],
        if (mediumBanners.length >= 2) ...[
          Row(
            children: [
              Expanded(
                child: MobileMenuMediumBanner(
                  imageUrl: mediumBanners[0].imageUrl,
                  title: 'Заточка и\nремонт',
                  isIconsPreloading: widget.isIconsPreloading,
                  onTap: () => _openBannerLink(mediumBanners[0].linkUrl),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: MobileMenuMediumBanner(
                  imageUrl: mediumBanners[1].imageUrl,
                  title: 'Запись в\nБ-Рощу',
                  isIconsPreloading: widget.isIconsPreloading,
                  onTap: () => _openBannerLink(mediumBanners[1].linkUrl),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
        ],
        if (_currentCategories.isNotEmpty) ...[
          MobileMenuCategoryGrid(
            categories: _currentCategories,
            itemSize: categorySize,
            onTap: _onCategoryTap,
          ),
        ],
        SizedBox(height: bottomNavHeight),
      ],
    );
  }

  Widget _buildCategoriesView(double screenWidth, double bottomPadding) {
    if (_currentCategories.isEmpty) {
      return Center(
        child: Text(
          'Нет категорий',
          style: TextStyle(color: context.colors.textMuted),
        ),
      );
    }
    final itemWidth = (screenWidth - 32 - 4) / 3;
    final bottomNavHeight = 80.0 + bottomPadding;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        const SizedBox(height: 8),
        if (_navStack.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _navigateToCatalog(_navStack.last.parentId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.brand,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Все товары — ${_navStack.last.parentName}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        MobileMenuCategoryGrid(
          categories: _currentCategories,
          itemSize: itemWidth,
          onTap: _onCategoryTap,
        ),
        SizedBox(height: bottomNavHeight),
      ],
    );
  }
}

/// Пункт навигации меню (категории + подпись).
class MenuNavItem {
  /// Создаёт пункт.
  MenuNavItem({
    required this.categories,
    required this.title,
    required this.parentId,
    required this.parentName,
  });

  /// Категории.
  final List<MenuCategory> categories;

  /// Заголовок.
  final String title;

  /// ID родителя.
  final int parentId;

  /// Имя родителя.
  final String parentName;
}
