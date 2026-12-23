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
import 'package:beauty_rosha/widgets/image_loader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
                      ? _buildMainHeader()
                      : _buildSubcategoryHeader(),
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

  Widget _buildMainHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: _openCityPicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.location_on,
                    color: context.colors.brand,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _city,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down,
                    color: context.colors.brand,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: widget.onNotificationsTap,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: context.colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  Center(
                    child: SvgPicture.asset(
                      'assets/icons/kolokol.svg',
                      width: 22,
                      height: 22,
                      colorFilter: ColorFilter.mode(
                        context.colors.textSecondary,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                  if (widget.menuData.unreadNotifications > 0)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 18),
                        height: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: context.colors.brand,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Center(
                          child: Text(
                            widget.menuData.unreadNotifications > 99
                                ? '99+'
                                : '${widget.menuData.unreadNotifications}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubcategoryHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
      child: Row(
        children: [
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.arrow_back, color: context.colors.error, size: 22),
            onPressed: _goBack,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          ),
          Expanded(
            child: Text(
              _currentTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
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
          _buildFeaturedBanner(
            imageUrl: featuredBanners.first.imageUrl,
            linkUrl: featuredBanners.first.linkUrl,
          ),
          const SizedBox(height: 2),
        ],
        if (mediumBanners.length >= 2) ...[
          Row(
            children: [
              Expanded(
                child: _buildMediumBanner(
                  imageUrl: mediumBanners[0].imageUrl,
                  linkUrl: mediumBanners[0].linkUrl,
                  title: 'Заточка и\nремонт',
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: _buildMediumBanner(
                  imageUrl: mediumBanners[1].imageUrl,
                  linkUrl: mediumBanners[1].linkUrl,
                  title: 'Запись в\nБ-Рощу',
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
        ],
        if (_currentCategories.isNotEmpty) ...[
          ..._chunkCategories(_currentCategories, 3).map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                children: [
                  for (var i = 0; i < row.length; i++) ...[
                    if (i > 0) const SizedBox(width: 2),
                    SizedBox(
                      width: categorySize,
                      height: categorySize,
                      child: _buildCategoryItem(
                        imageUrl: row[i].iconUrl ?? row[i].imageUrl,
                        label: row[i].name,
                        onTap: () => _onCategoryTap(row[i]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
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
        ..._chunkCategories(_currentCategories, 3).map(
          (row) => Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              children: [
                for (var i = 0; i < row.length; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  SizedBox(
                    width: itemWidth,
                    height: itemWidth,
                    child: _buildCategoryItem(
                      imageUrl: row[i].iconUrl ?? row[i].imageUrl,
                      label: row[i].name,
                      onTap: () => _onCategoryTap(row[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        SizedBox(height: bottomNavHeight),
      ],
    );
  }

  Widget _buildFeaturedBanner({
    required String imageUrl,
    required String linkUrl,
  }) {
    return GestureDetector(
      onTap: () => _openBannerLink(linkUrl),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ImageLoader(
                imageUrl: imageUrl,
                width: double.infinity,
                height: double.infinity,
              ),
              // Градиент для читаемости текста слева
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.6],
                  ),
                ),
              ),
              // Текст поверх
              Positioned(
                left: 15,
                top: 0,
                bottom: 0,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: MediaQuery.of(context).size.width * 0.45,
                    child: const Text(
                      'Твой сервис\nонлайн-записи',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontWeight: FontWeight.w700,
                        fontSize: 24,
                        height: 1.1,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 2),
                            blurRadius: 4,
                            color: Colors.black38,
                          ),
                        ],
                      ),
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

  Widget _buildMediumBanner({
    required String imageUrl,
    required String linkUrl,
    required String title,
  }) {
    if (widget.isIconsPreloading) {
      return const SkeletonBox(
        height: double.infinity,
        width: double.infinity,
        borderRadius: 16,
      );
    }
    return GestureDetector(
      onTap: () => _openBannerLink(linkUrl),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 1 / 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ImageLoader(
                imageUrl: imageUrl,
                width: double.infinity,
                height: double.infinity,
              ),
              // Текст поверх
              Positioned(
                left: 15,
                top: 15,
                right: 15,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    height: 1.1,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        offset: Offset(0, 2),
                        blurRadius: 4,
                        color: Colors.black45,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryItem({
    required String? imageUrl,
    required String label,
    required VoidCallback onTap,
  }) {
    if (widget.isIconsPreloading) {
    } else {}
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: context.colors.surfaceAlt,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl != null && imageUrl.isNotEmpty)
              ImageLoader(
                imageUrl: imageUrl,
                width: double.infinity,
                height: double.infinity,
                errorIcon: Icons.category,
              )
            else
              Center(
                child: Icon(
                  Icons.category,
                  size: 24,
                  color: context.colors.textMuted,
                ),
              ),
            // Текст поверх (градиент + label)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x73000000), Color(0x00000000)],
                  ),
                ),
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  softWrap: true,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: -0.2,
                    shadows: [
                      Shadow(
                        color: Color(0x66000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<List<MenuCategory>> _chunkCategories(
    List<MenuCategory> list,
    int chunkSize,
  ) {
    final chunks = <List<MenuCategory>>[];
    for (var i = 0; i < list.length; i += chunkSize) {
      final end = (i + chunkSize < list.length) ? i + chunkSize : list.length;
      chunks.add(list.sublist(i, end));
    }
    return chunks;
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
