import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/screens/checkout/widgets/courier_address_screen.dart';
import 'package:beauty_rosha/services/delivery_service.dart';
import 'package:beauty_rosha/services/service_service.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/common/base_map.dart';
import 'package:beauty_rosha/widgets/common/gradient_button.dart';
import 'package:beauty_rosha/widgets/common/support_icon_with_badge.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
// lib/screens/service/service_screen.dart
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Экран сервиса (цены, магазины, курьер).
class ServiceScreen extends StatefulWidget {
  /// Создаёт экран.
  const ServiceScreen({super.key});

  @override
  State<ServiceScreen> createState() => _ServiceScreenState();
}

class _ServiceScreenState extends State<ServiceScreen>
    with TickerProviderStateMixin {
  final _itemsController = TextEditingController();
  bool _agreed = false;
  bool _loading = false;
  bool _success = false;
  String? _selectedDate;
  String? _selectedTime;
  List<Map<String, dynamic>> _dates = [];
  bool _loadingDates = false;
  String _courierAddress = '';
  Map<String, String>? _addressDetails;

  AnimationController? _carouselAnimController;
  late PageController _pageController;
  int _currentPage = 0;

  List<String> get _availableTimes {
    if (_selectedDate == null) return [];
    final row = _dates.firstWhere(
      (d) => d['value'] == _selectedDate,
      orElse: () => <String, dynamic>{'slots': <String>[]},
    );
    return asList<String>(row['slots']) ?? [];
  }

  // 🔥 Единый источник цен — /api/service/prices
  // Fallback: если API недоступен
  List<Map<String, dynamic>> _sharpening = [
    {'name': 'Маникюрные ножницы и твизеры', 'price': 350},
    {'name': 'Кусачки маникюрные/педикюрные', 'price': 400},
    {'name': 'Книпсер', 'price': 200},
    {'name': 'Парикмахерские ножницы', 'price': 700},
    {'name': 'Ножи для машинки', 'price': 700},
    {'name': 'Реставрация ножниц', 'price': 1400},
    {'name': 'Пинцет', 'price': 300},
    {'name': 'Пушер/шабер', 'price': 300},
    {'name': 'Ремонт пружины кусачек', 'price': 150},
  ];

  List<Map<String, dynamic>> _repairs = [
    {'name': 'Чистка наконечника', 'price': 'от 700 руб'},
    {'name': 'Замена переднего подшипника', 'price': 'от 600 руб'},
    {'name': 'Замена заднего подшипника', 'price': 'от 600 руб'},
    {'name': 'Замена радиального подшипника', 'price': 'от 600 руб'},
    {'name': 'Замена щёток', 'price': 'от 600 руб'},
    {'name': 'Замена/ремонт двигателя', 'price': 'от 3 000 руб'},
    {'name': 'Замена/ремонт провода', 'price': 'договорная'},
    {'name': 'Ремонт блока управления', 'price': 'договорная'},
    {'name': 'Замена цанги', 'price': 'договорная'},
  ];

  Map<String, dynamic> _courierPrices = {};
  Map<String, dynamic> _contact = {};
  final ScrollController _scrollController = ScrollController();
  bool _showBottomButton = true;
  final GlobalKey _formKey = GlobalKey();

  /// 🔥 Загружаем цены из API
  Future<void> _loadPrices() async {
    final result = await ServiceService.getPrices();
    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        'ServiceScreen',
        'Prices load failed',
        result.errorOrNull,
      );
      return;
    }

    final data = result.valueOrNull;
    if (data == null) return;

    setState(() {
      _sharpening = List<Map<String, dynamic>>.from(
        (asList<Map<String, dynamic>>(data['sharpening']) ?? []).map(
          Map<String, dynamic>.from,
        ),
      );
      _repairs = List<Map<String, dynamic>>.from(
        (asList<Map<String, dynamic>>(data['repairs']) ?? []).map(
          Map<String, dynamic>.from,
        ),
      );
      _courierPrices = asMap(data['courier']) ?? {};
      _contact = asMap(data['contact']) ?? {};
    });
  }

  @override
  void initState() {
    _scrollController.addListener(_onScroll);
    super.initState();
    _loadPrices();
    _loadSchedule();

    _carouselAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pageController = PageController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startCarouselAnimation();
    });
  }

  void _startCarouselAnimation() {
    Future.doWhile(() async {
      await Future<void>.delayed(const Duration(seconds: 3));
      if (!mounted || _carouselAnimController == null) return false;

      if (!_pageController.hasClients) return true;

      final totalPages = (_sharpening.length / 2).ceil();
      if (totalPages <= 1) return false;

      final nextPage = (_currentPage + 1) % totalPages;

      _carouselAnimController!.forward(from: 0);

      await Future<void>.delayed(const Duration(milliseconds: 500));

      if (mounted && _pageController.hasClients) {
        try {
          _pageController.animateToPage(
            nextPage,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        } on Exception catch (_) {
          // Игнорируем ошибки при переключении
        }
      }

      return mounted;
    });
  }

  Future<void> _loadSchedule() async {
    setState(() => _loadingDates = true);
    final dates = await DeliveryService.courierSlots();

    if (!mounted) return;

    _dates = dates
        .map<Map<String, dynamic>>(
          (d) => <String, dynamic>{
            'value': d['value'] as String,
            'label': d['display'] as String,
            'chip_label': d['chip_label'] as String,
            'slots': asList<String>(d['slots']) ?? [],
          },
        )
        .toList();

    // Выбираем первую дату, где есть слоты
    _selectedDate = null;
    _selectedTime = null;
    for (final d in _dates) {
      final slots = asList<String>(d['slots']) ?? [];
      if (slots.isNotEmpty) {
        _selectedDate = d['value'] as String;
        _selectedTime = slots.first;
        break;
      }
    }

    if (_selectedDate == null && _dates.isNotEmpty) {
      _selectedDate = _dates.first['value'] as String;
    }

    setState(() => _loadingDates = false);
  }

  Future<void> _openAddressMap() async {
    if (!context.read<CityProvider>().deliveryMethods.contains('courier')) {
      return;
    }
    final result = await Navigator.of(context, rootNavigator: true)
        .push<Map<String, String>>(
          MaterialPageRoute<Map<String, String>>(
            builder: (_) {
              final cityProvider = context.read<CityProvider>();
              return CourierAddressScreen(
                initialCity: cityProvider.city,
                userLatitude: cityProvider.cityLat,
                userLongitude: cityProvider.cityLng,
              );
            },
          ),
        );
    if (!mounted || result == null) return;
    setState(() {
      _courierAddress = result['address'] ?? '';
      _addressDetails = result;
    });
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!_agreed) return;
    if (_selectedTime == null) {
      showAppleSnackBar(context, 'Выберите время доставки');
      return;
    }

    setState(() => _loading = true);

    try {
      final result = await ServiceService.submitCourierRequest(
        address: _courierAddress,
        apartment: _addressDetails?['apartment'] ?? '',
        floor: _addressDetails?['floor'] ?? '',
        entrance: _addressDetails?['entrance'] ?? '',
        doorphone: _addressDetails?['doorphone'] ?? '',
        comment: _addressDetails?['comment'] ?? '',
        date: _selectedDate!,
        time: _selectedTime!,
        items: _itemsController.text.trim(),
        region: context.read<CityProvider>().region,
      );

      if (!mounted) return;

      if (result.isFailure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.errorOrNull?.userMessage ?? 'Ошибка')),
        );
        setState(() => _loading = false);
        return;
      }

      setState(() {
        _success = true;
        _loading = false;
      });
    } on Exception catch (_) {
      if (!mounted) return;
      showAppleSnackBar(context, 'Ошибка соединения');
      setState(() => _loading = false);
    }
  }

  void _onScroll() {
    final offset = _scrollController.hasClients
        ? _scrollController.offset
        : 0.0;
    final show = offset < 120.0;
    if (show != _showBottomButton) {
      setState(() => _showBottomButton = show);
    }
  }

  void _scrollToForm() {
    final ctx = _formKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _itemsController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _pageController.dispose();
    _carouselAnimController?.dispose();
    super.dispose();
  }

  String _courierNote() {
    return asString(_courierPrices['combinedNote']) ??
        '0 руб при заказе от 4 000 руб';
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    final cityProvider = context.watch<CityProvider>();
    final courierAvailable = cityProvider.deliveryMethods.contains('courier');
    final cityName = cityProvider.city;
    final courierUnavailableMessage = cityProvider.courierUnavailableMessage;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDarkTheme
            ? Brightness.light
            : Brightness.dark,
        statusBarBrightness: isDarkTheme ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: context.colors.surfaceAlt,
        body: Stack(
          children: [
            Positioned.fill(
              child: Column(
                children: [
                  SizedBox(height: topPadding + 48),
                  Expanded(
                    child: _success
                        ? _buildSuccess()
                        : _buildForm(
                            courierAvailable: courierAvailable,
                            cityName: cityName,
                            courierUnavailableMessage:
                                courierUnavailableMessage,
                          ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
                child: Container(
                  padding: EdgeInsets.only(top: topPadding, bottom: 4),
                  color: context.colors.surface,
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back,
                          color: context.colors.error,
                          size: 22,
                        ),
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 40,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Сервисный центр',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () async {
                            final url = Uri.parse(
                              'tel:${_contact['phoneLink'] ?? '+79208447732'}',
                            );
                            if (await canLaunchUrl(url)) {
                              await launchUrl(url);
                            }
                          },
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: context.colors.surfaceAlt,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: SupportIconWithBadge(
                                color: context.colors.textSecondary,
                                padding: 0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!_success)
              Positioned(
                bottom: bottomPadding > 0 ? bottomPadding + 5 : 16,
                left: 16,
                right: 16,
                child: IgnorePointer(
                  ignoring: !_showBottomButton,
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    offset: _showBottomButton
                        ? Offset.zero
                        : const Offset(0, 1.2),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 250),
                      opacity: _showBottomButton ? 1 : 0,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              context.colors.brand,
                              context.colors.brandDark,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: context.colors.brand.withValues(
                                alpha: 0.35,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                            BoxShadow(
                              color: context.colors.brand.withValues(
                                alpha: 0.15,
                              ),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: _scrollToForm,
                            borderRadius: BorderRadius.circular(16),
                            splashColor: Colors.white.withValues(alpha: 0.2),
                            highlightColor: Colors.white.withValues(alpha: 0.1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 16,
                              ),
                              child: const Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Вызвать курьера',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: -0.2,
                                    ),
                                    maxLines: 1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccess() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: context.colors.successBg,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.check,
                size: 40,
                color: context.colors.successText,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Заявка принята!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Мы свяжемся с вами в ближайшее время',
              style: TextStyle(fontSize: 14, color: context.colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm({
    required bool courierAvailable,
    required String cityName,
    required String courierUnavailableMessage,
  }) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final totalPages = (_sharpening.length / 2).ceil();

    return SingleChildScrollView(
      controller: _scrollController,
      padding: EdgeInsets.only(bottom: bottomPadding + 140),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [context.colors.brand, context.colors.brandDark],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Сервисный центр',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Заточка инструмента и ремонт оборудования\n'
                        'для бьюти-мастеров в Брянске',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Заточка инструмента',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (_carouselAnimController != null) ...[
                  SizedBox(
                    height: 100,
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (page) {
                        setState(() => _currentPage = page);
                        _carouselAnimController!.forward(from: 0);
                      },
                      itemCount: totalPages,
                      itemBuilder: (context, pageIndex) {
                        final firstIndex = pageIndex * 2;
                        final secondIndex = firstIndex + 1;

                        return AnimatedBuilder(
                          animation: _carouselAnimController!,
                          builder: (context, child) {
                            return Row(
                              children: [
                                Expanded(
                                  child: Transform.scale(
                                    scale:
                                        1.0 +
                                        (_carouselAnimController!.value * 0.03),
                                    child: Opacity(
                                      opacity:
                                          0.85 +
                                          (_carouselAnimController!.value *
                                              0.15),
                                      child: _buildServiceCard(
                                        _sharpening[firstIndex]['name']
                                            as String,
                                        _sharpening[firstIndex]['price'] as int,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: secondIndex < _sharpening.length
                                      ? Transform.scale(
                                          scale:
                                              1.0 +
                                              (_carouselAnimController!.value *
                                                  0.03),
                                          child: Opacity(
                                            opacity:
                                                0.85 +
                                                (_carouselAnimController!
                                                        .value *
                                                    0.15),
                                            child: _buildServiceCard(
                                              _sharpening[secondIndex]['name']
                                                  as String,
                                              _sharpening[secondIndex]['price']
                                                  as int,
                                            ),
                                          ),
                                        )
                                      : const SizedBox(),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                  if (totalPages > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(totalPages, (index) {
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: index == _currentPage ? 16 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: index == _currentPage
                                    ? context.colors.brand
                                    : context.colors.border,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 24),

                const Text(
                  'Ремонт и диагностика',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoCard(
                        'Диагностика',
                        'Бесплатная диагностика оборудования.',
                        'Бесплатно',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildInfoCard(
                        'Ремонтные работы',
                        'Замена подшипников, щёток, чистка.',
                        'от 700 руб',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildRepairList(),
                const SizedBox(height: 24),

                const Text(
                  'Курьерская доставка по Брянску',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoCard(
                        'Забор инструмента',
                        'Курьер заберёт по вашему адресу.',
                        _courierPrices['pickup']?.toString() ?? 'от 400 руб',
                        note:
                            _courierPrices['pickupNote']?.toString() ??
                            '0 руб при заказе от 2 000 руб',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildInfoCard(
                        'Доставка готового',
                        'Курьер привезёт обратно.',
                        _courierPrices['delivery']?.toString() ?? 'от 400 руб',
                        note:
                            _courierPrices['deliveryNote']?.toString() ??
                            '0 руб при заказе от 2 000 руб',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.colors.border),
                  ),
                  child: Text(
                    'Забор + доставка: '
                    '${_courierPrices['combined'] ?? '800 руб'}\n'
                    '${_courierNote()}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Мы на карте',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    height: 200,
                    child: BaseMap(
                      initialCenter: const LatLng(53.229247, 34.322058),
                      initialZoom: 15,
                      markers: [
                        Marker(
                          point: const LatLng(53.229247, 34.322058),
                          width: 40,
                          height: 40,
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 40,
                            height: 40,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Container(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Вызвать курьера',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: context.colors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_courierAddress.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: context.colors.surfaceAlt,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: context.colors.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.location_on_outlined,
                                      size: 18,
                                      color: context.colors.brand,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Выбранный адрес',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: context.colors.textMuted,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            _courierAddress,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: context.colors.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: _openAddressMap,
                                      child: Text(
                                        'Изменить',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.colors.brand,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (courierAvailable) ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: context.colors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: context.colors.border,
                                  ),
                                ),
                                child: Text(
                                  'Вы можете вызвать курьера для забора или '
                                  'доставки оборудования и инструмента.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: context.colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                            if (courierAvailable &&
                                _courierAddress.isNotEmpty &&
                                _loadingDates)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: context.colors.brand,
                                  ),
                                ),
                              )
                            else if (courierAvailable &&
                                _courierAddress.isNotEmpty &&
                                _dates.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                'ДАТА',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: 36,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  children: _dates.map((d) {
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: GestureDetector(
                                        onTap: () => setState(() {
                                          _selectedDate = asString(d['value']);
                                          _selectedTime =
                                              _availableTimes.isNotEmpty
                                              ? _availableTimes[0]
                                              : null;
                                        }),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _selectedDate == d['value']
                                                ? context.colors.brandLight
                                                : context.colors.surface,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color: _selectedDate == d['value']
                                                  ? context.colors.brand
                                                  : context.colors.border,
                                              width: 2,
                                            ),
                                          ),
                                          child: Text(
                                            asString(d['chip_label']) ?? '',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: _selectedDate == d['value']
                                                  ? context.colors.brand
                                                  : context
                                                        .colors
                                                        .textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'ВРЕМЯ',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              if (_availableTimes.isEmpty)
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: context.colors.brandLight,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    'На выбранную дату нет доступных слотов',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.colors.brand,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                )
                              else
                                SizedBox(
                                  height: 36,
                                  child: ListView(
                                    scrollDirection: Axis.horizontal,
                                    children: _availableTimes.map((t) {
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          right: 6,
                                        ),
                                        child: GestureDetector(
                                          onTap: () =>
                                              setState(() => _selectedTime = t),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _selectedTime == t
                                                  ? context.colors.brandLight
                                                  : context.colors.surface,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: _selectedTime == t
                                                    ? context.colors.brand
                                                    : context.colors.border,
                                                width: 2,
                                              ),
                                            ),
                                            child: Text(
                                              t.replaceAll('-', ' до '),
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: _selectedTime == t
                                                    ? context.colors.brand
                                                    : context
                                                          .colors
                                                          .textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                            ],
                            if (courierAvailable) ...[
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: Checkbox(
                                      value: _agreed,
                                      onChanged: (v) =>
                                          setState(() => _agreed = v ?? false),
                                      activeColor: context.colors.brand,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () async {
                                        final uri = Uri.parse(
                                          'https://бьютироща.рф/privacy',
                                        );
                                        if (await canLaunchUrl(uri)) {
                                          await launchUrl(
                                            uri,
                                            mode:
                                                LaunchMode.externalApplication,
                                          );
                                        }
                                      },
                                      child: Text.rich(
                                        TextSpan(
                                          text:
                                              'Согласен с правилами '
                                              'и условиями '
                                              'забора '
                                              'и доставки инструмента, '
                                              'а также ',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: context.colors.textMuted,
                                          ),
                                          children: [
                                            TextSpan(
                                              text:
                                                  'политикой '
                                                  'конфиденциальности.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: context.colors.brand,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (!courierAvailable)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: context.colors.brand.withValues(
                                      alpha: 0.3,
                                    ),
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  courierUnavailableMessage.isNotEmpty
                                      ? courierUnavailableMessage
                                      : 'Курьер недоступен по этому адресу',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: context.colors.brand,
                                  ),
                                ),
                              )
                            else ...[
                              const SizedBox(height: 16),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                switchInCurve: Curves.easeOut,
                                switchOutCurve: Curves.easeIn,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SizeTransition(
                                      sizeFactor: animation,
                                      alignment: Alignment.topCenter,
                                      child: child,
                                    ),
                                  );
                                },
                                child: _courierAddress.isEmpty
                                    ? SizedBox(
                                        key: const ValueKey('call-courier'),
                                        width: double.infinity,
                                        child: GradientButton(
                                          text: 'Вызвать курьера',
                                          onPressed: (_agreed && !_loading)
                                              ? _openAddressMap
                                              : null,
                                          isLoading: _loading,
                                          fontSize: 15,
                                        ),
                                      )
                                    : SizedBox(
                                        key: const ValueKey('send-request'),
                                        width: double.infinity,
                                        child: GradientButton(
                                          text: 'Отправить заявку',
                                          onPressed:
                                              (_agreed &&
                                                  !_loading &&
                                                  _selectedTime != null)
                                              ? _submit
                                              : null,
                                          isLoading: _loading,
                                          fontSize: 15,
                                        ),
                                      ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Center(
                  child: GestureDetector(
                    onTap: () async {
                      final url = Uri.parse(
                        'tel:${_contact['phoneLink'] ?? '+79208447732'}',
                      );
                      if (await canLaunchUrl(url)) await launchUrl(url);
                    },
                    child: Text.rich(
                      TextSpan(
                        text: 'Или позвоните: ',
                        style: TextStyle(
                          fontSize: 14,
                          color: context.colors.textMuted,
                        ),
                        children: [
                          TextSpan(
                            text:
                                _contact['phone']?.toString() ??
                                '+7 (920) 844-77-32',
                            style: TextStyle(
                              color: context.colors.brand,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(String name, int price) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            name,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            'от $price руб',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.colors.brand,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    String title,
    String subtitle,
    String price, {
    String? note,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: context.colors.textMuted),
          ),
          const SizedBox(height: 6),
          Text(
            price,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.colors.brand,
            ),
          ),
          if (note != null)
            Text(
              note,
              style: TextStyle(
                fontSize: 11,
                color: context.colors.textDisabled,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRepairList() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Популярные ремонтные работы',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          ..._repairs.map(
            (r) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      r['name'] as String,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    r['price'] as String,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.colors.brand,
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
}
