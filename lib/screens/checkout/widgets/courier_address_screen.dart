// lib/screens/checkout/widgets/courier_address_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/checkout/models/courier_address.dart';
import 'package:beauty_rosha/screens/checkout/services/address_suggest_service.dart';
import 'package:beauty_rosha/services/geolocation_service.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/common/base_map.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

part 'courier_address/courier_address_map.dart';

/// Ввод адреса для курьерской доставки.
class CourierAddressScreen extends StatefulWidget {
  /// Создаёт экран.
  const CourierAddressScreen({
    super.key,
    this.initialAddress = '',
    this.initialCity,
    this.userLatitude,
    this.userLongitude,
  });

  /// Начальный адрес.
  final String initialAddress;

  /// Начальный город.
  final String? initialCity;

  /// Широта пользователя.
  final double? userLatitude;

  /// Долгота пользователя.
  final double? userLongitude;

  static final Geocoding _realGeocoding = Geocoding(locale: const Locale('ru'));
  static Geocoding? _geocodingOverride;

  /// DI-seam: подменить Geocoding (тесты).
  static Geocoding? get geocoding => _geocodingOverride;
  static set geocoding(Geocoding geocoding) => _geocodingOverride = geocoding;

  /// Сбросить к реальному Geocoding.
  static void resetGeocoding() {
    _geocodingOverride = null;
  }

  static Geocoding get _geocoding => _geocodingOverride ?? _realGeocoding;

  @override
  State<CourierAddressScreen> createState() => _CourierAddressScreenState();
}

class _CourierAddressScreenState extends State<CourierAddressScreen> {
  final _addressController = TextEditingController();
  MapController? _mapController;
  final FocusNode _addressFocus = FocusNode();

  List<Map<String, dynamic>> _suggestions = [];
  LatLng? _selectedLatLng; // F-4a: красный маркер выбранной подсказки

  bool _showSuggestions = false;
  bool _ignoreTextChanges = false;

  final _apartmentController = TextEditingController();
  final _floorController = TextEditingController();
  final _entranceController = TextEditingController();
  final _doorphoneController = TextEditingController();
  final _commentController = TextEditingController();

  bool _showDetails = false;
  bool _addressError = false;
  String _errorText = '';

  // Анимация подъёма формы
  bool _isAddressFocused = false;
  bool _isLocating = false;
  Position? _cachedPosition;
  Future<Position?>? _positionFuture;

  @override
  void initState() {
    super.initState();
    _addressController.text = widget.initialAddress;
    _addressController.addListener(_onAddressChanged);

    _addressFocus.addListener(() {
      if (!mounted) return;
      setState(() {
        _isAddressFocused = _addressFocus.hasFocus;
      });
    });

    // Предзагрузка геолокации в фоне — чтобы к моменту нажатия
    // кнопки координаты уже были готовы
    _preloadLocation();
  }

  Future<void> _preloadLocation() async {
    _positionFuture ??= GeolocationService.getAccuratePosition();
    final pos = await _positionFuture;
    if (mounted && pos != null) {
      _cachedPosition = pos;
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _addressFocus.dispose();
    _apartmentController.dispose();
    _floorController.dispose();
    _entranceController.dispose();
    _doorphoneController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _onAddressChanged() async {
    if (_ignoreTextChanges) return;

    if (_addressError) {
      setState(() {
        _addressError = false;
        _errorText = '';
      });
    }

    final text = _addressController.text.trim();

    if (text.length >= 3) {
      final suggestions = await AddressSuggestService.suggest(text);
      if (mounted) {
        setState(() {
          _suggestions = suggestions;
          _showSuggestions = _suggestions.isNotEmpty;
        });
      }
    } else {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
    }
  }

  void _selectSuggestion(Map<String, dynamic> suggestion) {
    _ignoreTextChanges = true;
    _addressController.text = CourierAddress.fromSuggestion(suggestion);

    setState(() {
      _showSuggestions = false;
      _suggestions = [];
      _addressError = false;
      _errorText = '';
    });

    FocusScope.of(context).unfocus();
    _ignoreTextChanges = false;

    final coords = CourierAddress.coordsFromSuggestion(suggestion);
    if (coords != null) {
      final latLng = LatLng(coords.lat!, coords.lon!);
      if (mounted) {
        setState(() => _selectedLatLng = latLng);
        _mapController?.move(latLng, 16);
      }
    }
  }

  Future<void> _moveToUserLocation() async {
    // 1. Если координаты уже готовы (предзагрузка) — применяем сразу
    if (_cachedPosition != null) {
      unawaited(_applyPosition(_cachedPosition!));
      return;
    }

    // 2. Иначе — ждём текущий запрос (или запускаем новый)
    setState(() => _isLocating = true);
    _positionFuture ??= GeolocationService.getAccuratePosition();
    final position = await _positionFuture;
    if (!mounted) return;
    setState(() => _isLocating = false);

    if (position == null) {
      showAppleSnackBar(context, 'Не удалось определить местоположение');
      _positionFuture = null; // сброс, чтобы попробовать снова
      return;
    }

    _cachedPosition = position;
    unawaited(_applyPosition(position));
  }

  Future<void> _applyPosition(Position position) async {
    // Двигаем карту
    _mapController?.move(LatLng(position.latitude, position.longitude), 16);

    // Обратное геокодирование → обновляем адрес
    try {
      final placemarks = await CourierAddressScreen._geocoding
          .placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty && mounted) {
        _updateAddressFromPlacemark(placemarks.first);
      }
    } on Exception catch (_) {
      // Игнорируем ошибки геокодирования
    }
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventMoveEnd) {
      final center =
          _mapController?.camera.center ?? const LatLng(53.23, 34.32);
      _reverseGeocode(center);
    }
  }

  Future<void> _reverseGeocode(LatLng center) async {
    try {
      final placemarks = await CourierAddressScreen._geocoding
          .placemarkFromCoordinates(center.latitude, center.longitude);
      if (placemarks.isNotEmpty && mounted) {
        _updateAddressFromPlacemark(placemarks.first);
      }
    } on Exception catch (_) {}
  }

  void _updateAddressFromPlacemark(Placemark p) {
    final fullAddress = CourierAddress.fromPlacemark(p);
    if (fullAddress.isEmpty) return;

    _ignoreTextChanges = true;
    _addressController.text = fullAddress;
    _ignoreTextChanges = false;

    _onAddressChanged();
  }

  void _confirmAddress() {
    // SSOT: если пользователь не кликнул подсказку — берём первую
    // (канонический адрес + координаты с сервера /api/address/suggest).
    // Dadata вызывается при вводе (debounce, _onAddressChanged);
    // здесь не дёргаем сеть — не блокируем переход и не ломаем тесты.
    if (_suggestions.isNotEmpty) {
      final current = _addressController.text.trim();
      final first = _suggestions.first;
      final firstValue = (first['value'] as String?)?.trim() ?? '';
      if (firstValue.isNotEmpty && current != firstValue) {
        _ignoreTextChanges = true;
        _addressController.text = CourierAddress.fromSuggestion(first);
        _ignoreTextChanges = false;
        final coords = CourierAddress.coordsFromSuggestion(first);
        if (coords != null && coords.lat != null && coords.lon != null) {
          _selectedLatLng = LatLng(coords.lat!, coords.lon!);
        }
        _showSuggestions = false;
        _suggestions = [];
      }
    }

    final address = _addressController.text.trim();

    if (!CourierAddress.isValidText(address)) {
      setState(() {
        _addressError = true;
        _errorText = 'Укажите полный адрес';
      });
      return;
    }

    setState(() {
      _addressError = false;
      _errorText = '';
    });

    if (!_showDetails) {
      setState(() => _showDetails = true);
      return;
    }

    Navigator.pop(context, {
      'address': address,
      'apartment': _apartmentController.text,
      'floor': _floorController.text,
      'entrance': _entranceController.text,
      'doorphone': _doorphoneController.text,
      'comment': _commentController.text,
    });
  }

  void _clearSelectedLatLng() {
    setState(() => _selectedLatLng = null);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: context.colors.surfaceAlt,
      resizeToAvoidBottomInset: false,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Column(
            children: [
              // Хедер
              Container(
                height: 56,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: context.colors.border),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: context.colors.textPrimary,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(
                        _showDetails
                            ? 'Детали доставки'
                            : 'Укажите адрес доставки',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              // Контент
              Expanded(
                child: _showDetails
                    ? _buildDetailsForm()
                    : _buildMapAndForm(bottomInset),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок
          Text(
            'Адрес',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.colors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.colors.border),
            ),
            child: Text(
              _addressController.text,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: context.colors.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _apartmentController,
                  style: _inputStyle,
                  decoration: const InputDecoration(hintText: 'Квартира'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _floorController,
                  style: _inputStyle,
                  decoration: const InputDecoration(hintText: 'Этаж'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _entranceController,
                  style: _inputStyle,
                  decoration: const InputDecoration(hintText: 'Подъезд'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _doorphoneController,
                  style: _inputStyle,
                  decoration: const InputDecoration(hintText: 'Домофон'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _commentController,
            maxLines: 3,
            style: _inputStyle,
            decoration: const InputDecoration(hintText: 'Комментарий курьеру'),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _confirmAddress,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.brand,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Сохранить адрес',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Общий стиль для полей ввода
  TextStyle get _inputStyle => TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w500,
    color: context.colors.textPrimary,
    letterSpacing: -0.2,
  );
}
