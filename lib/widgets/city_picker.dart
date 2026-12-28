// lib/widgets/city_picker.dart
import 'dart:async';

import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/services/city_service.dart';
import 'package:beauty_rosha/widgets/city_picker/city_picker_default_content.dart';
import 'package:beauty_rosha/widgets/city_picker/city_picker_search_field.dart';
import 'package:beauty_rosha/widgets/city_picker/city_picker_search_results.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Выбор города (поиск, геолокация, подсказки).
class CityPicker extends StatefulWidget {
  /// Создаёт выбор.
  const CityPicker({required this.onSelect, super.key});

  /// Колбэк выбора (город, страна).
  final void Function(String city, String country) onSelect;

  @override
  State<CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<CityPicker> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  final _searchResults = <Map<String, dynamic>>[];
  bool _isSearching = false;
  bool _isDetectingLocation = false;
  String? _locationError;
  Timer? _debounceTimer;

  final _popularCities = <Map<String, dynamic>>[
    {'city': 'Москва', 'country': 'Россия'},
    {'city': ApiConfig.defaultCity, 'country': 'Россия'},
    {'city': 'Санкт-Петербург', 'country': 'Россия'},
    {'city': 'Казань', 'country': 'Россия'},
    {'city': 'Воронеж', 'country': 'Россия'},
    {'city': 'Минск', 'country': 'Беларусь'},
    {'city': 'Гомель', 'country': 'Беларусь'},
    {'city': 'Астана', 'country': 'Казахстан'},
    {'city': 'Алматы', 'country': 'Казахстан'},
  ];

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _searchFocus.removeListener(_onFocusChange);
    _searchController.dispose();
    _searchFocus.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();

    final trimmed = query.trim();
    if (trimmed.length < 2) {
      if (mounted) {
        setState(() {
          _searchResults.clear();
          _isSearching = false;
        });
      }
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      if (!mounted) return;
      setState(() => _isSearching = true);

      try {
        // SSOT (правило 120): города — /api/city/search (CityService).
        // Отрадное (Брянский район) — есть (Dadata-адресный suggest
        // фильтруется CourierZoneService и отсекает его).
        final cities = await CityService.searchCities(trimmed);

        if (mounted) {
          setState(() {
            _searchResults
              ..clear()
              ..addAll(cities);
            _isSearching = false;
          });
        }
      } on Exception catch (_) {
        if (mounted) setState(() => _isSearching = false);
      }
    });
  }

  Future<void> _detectCurrentLocation() async {
    if (_isDetectingLocation) return;
    setState(() {
      _isDetectingLocation = true;
      _locationError = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _isDetectingLocation = false;
            _locationError = 'Включите геолокацию в настройках устройства';
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _isDetectingLocation = false;
            _locationError =
                'Нет доступа к геопозиции — выберите город вручную';
          });
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );

      final detected = await CityService.detectCity(
        position.latitude,
        position.longitude,
      );

      final detectedCity = detected?['city']?.trim() ?? '';
      final detectedCountry = detected?['country']?.trim();

      if (detectedCity.isEmpty) {
        if (mounted) {
          setState(() {
            _isDetectingLocation = false;
            _locationError = 'Не удалось определить город по координатам';
          });
        }
        return;
      }

      if (!mounted) return;
      setState(() => _isDetectingLocation = false);
      _selectCity(
        detectedCity,
        (detectedCountry == null || detectedCountry.isEmpty)
            ? 'Россия'
            : detectedCountry,
      );
    } on Exception catch (_) {
      if (mounted) {
        setState(() {
          _isDetectingLocation = false;
          _locationError = 'Не удалось определить город — попробуйте поиск';
        });
      }
    }
  }

  void _selectCity(String city, String country, {String region = ''}) {
    _searchFocus.unfocus();
    context.read<CityProvider>().setCity(city, country, region: region);
    widget.onSelect(city, country);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final currentCity = context.watch<CityProvider>().city;
    final hasQuery = _searchController.text.trim().length >= 2;
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;
    final safeBottom = mediaQuery.padding.bottom;
    final maxSheetHeight = mediaQuery.size.height * 0.86;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                child: Text(
                  'Город доставки',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              CityPickerSearchField(
                controller: _searchController,
                focusNode: _searchFocus,
                onChanged: (value) {
                  setState(() {});
                  _onSearchChanged(value);
                },
                onClear: () {
                  _searchController.clear();
                  setState(_searchResults.clear);
                  _onSearchChanged('');
                },
              ),
              const SizedBox(height: 12),
              Flexible(
                child: hasQuery
                    ? CityPickerSearchResults(
                        colors: colors,
                        safeBottom: safeBottom,
                        isSearching: _isSearching,
                        results: _searchResults,
                        onSelectCity: (city, country, region) =>
                            _selectCity(city, country, region: region),
                      )
                    : CityPickerDefaultContent(
                        colors: colors,
                        currentCity: currentCity,
                        safeBottom: safeBottom,
                        isDetectingLocation: _isDetectingLocation,
                        locationError: _locationError,
                        popularCities: _popularCities,
                        onDetectLocation: _detectCurrentLocation,
                        onSelectCity: _selectCity,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
