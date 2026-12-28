// lib/screens/checkout/pickup_map_screen.dart
import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/pickup_format.dart';
import 'package:beauty_rosha/models/pickup_cluster.dart';
import 'package:beauty_rosha/models/pickup_point.dart';
import 'package:beauty_rosha/models/pickup_provider_meta.dart';
import 'package:beauty_rosha/providers/cart_provider.dart';
import 'package:beauty_rosha/providers/city_provider.dart';
import 'package:beauty_rosha/screens/checkout/pickup_map_preload.dart';
import 'package:beauty_rosha/screens/checkout/pickup_points_client.dart';
import 'package:beauty_rosha/screens/checkout/pickup_viewport_loader.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/services/geolocation_service.dart';
import 'package:beauty_rosha/widgets/city_picker.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/pickup/pickup_list_view.dart';
import 'package:beauty_rosha/widgets/pickup/pickup_map_header.dart';
import 'package:beauty_rosha/widgets/pickup/pickup_map_view.dart';
import 'package:beauty_rosha/widgets/pickup/pickup_point_popup.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

// ============================================================
// ЭКРАН
// ============================================================

/// Экран выбора ПВЗ на карте (`GET /api/pickup/points`, §2.3).
class PickupMapScreen extends StatefulWidget {
  /// Создаёт экран.
  const PickupMapScreen({super.key});

  @override
  State<PickupMapScreen> createState() => _PickupMapScreenState();
}

class _PickupMapScreenState extends State<PickupMapScreen> {
  static const _logTag = 'PickupMapScreen';

  bool _isMapView = true;
  PickupPoint? _selectedPoint;
  String? _lastCity;
  MapController? _mapController;

  List<PickupPoint> _allPoints = [];
  String _searchQuery = '';
  Timer? _searchDebounce;
  List<PickupPoint> _listPoints = [];
  bool _hasMore = true;
  int _offset = 0;
  int _total = 0;
  static const _pageSize = 20;
  final ScrollController _listScrollController = ScrollController();
  List<PickupCluster> _clusters = [];
  List<PickupPoint> _singles = [];

  final Set<String> _activeProviders = {
    'yandex',
    'ozon',
    'cdek',
    'fivepost',
    'russian_post',
  };
  bool _loading = true;
  String? _error;

  final TextEditingController _searchController = TextEditingController();

  LatLng? _userLocation;
  bool _isLocating = false;
  Position? _cachedPosition;
  Future<Position?>? _positionFuture;

  int _currentZoom = 12;
  LatLngBounds? _lastBounds;
  LatLng? _lastCityCenter;
  bool _mapReady = false;
  Timer? _debounce;
  bool _viewportLoading = false;
  final PickupViewportLoader _viewportLoader = PickupViewportLoader();

  ProviderMeta _getMeta(String provider) =>
      metaFor(provider, context.colors.textMuted);

  @override
  void initState() {
    super.initState();
    _loadPoints();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _preloadMapTiles();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newCity = context.watch<CityProvider>().city;
    if (_lastCity != null && _lastCity != newCity) {
      // 🔥 Город изменился — перезагружаем ПВЗ
      _lastCity = newCity;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadPoints();
      });
    } else {
      _lastCity = newCity;
    }

    // 18d-?: координаты города пришли (асинхронно, после city) — двигаем карту
    final newLat = context.watch<CityProvider>().cityLat;
    final newLng = context.watch<CityProvider>().cityLng;
    if (newLat != null && newLng != null) {
      final cityCenter = LatLng(newLat, newLng);
      if (_lastCityCenter != cityCenter) {
        _lastCityCenter = cityCenter;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_mapReady) return;
          _mapController?.move(cityCenter, _currentZoom.toDouble());
        });
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _preloadMapTiles() => preloadPickupMapTiles(context: context);

  Future<void> _loadPoints({String? search}) async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });

      final cart = context.read<CartProvider>();
      final cp = context.read<CityProvider>();
      final result = await PickupPointsClient.loadFirstPage(
        city: cp.city,
        region: cp.region,
        cartTotal: cart.finalTotal,
        search: (search ?? '').trim(),
        limit: _pageSize,
        isMounted: () => mounted,
      );

      if (!mounted || result == null) return;

      setState(() {
        if (result.outcome == PickupPointsOutcome.success) {
          _listPoints = result.points;
          _offset = result.points.length;
          _hasMore = result.hasMore;
          _total = result.total;
        } else {
          _error = result.error;
        }
        _loading = false;
      });
    } on Exception {
      if (mounted) {
        setState(() {
          _error = 'Ошибка загрузки';
          _loading = false;
        });
      }
    }
  }

  /// Догрузка следующих 100 ПВЗ (при скролле списка).
  Future<void> _loadMore() async {
    if (!_hasMore || _loading) return;

    setState(() => _loading = true);

    final cart = context.read<CartProvider>();
    final cp = context.read<CityProvider>();
    final result = await PickupPointsClient.loadMore(
      city: cp.city,
      region: cp.region,
      cartTotal: cart.finalTotal,
      search: _searchQuery.trim(),
      limit: _pageSize,
      offset: _offset,
      currentCount: _listPoints.length,
      isMounted: () => mounted,
    );
    if (!mounted || result == null) return;

    setState(() {
      if (result.outcome == PickupPointsOutcome.success) {
        _listPoints.addAll(result.points);
        _offset += result.points.length;
        _hasMore = result.hasMore;
        _total = result.total;
      } else if (result.outcome == PickupPointsOutcome.noData) {
        _hasMore = false;
      }
      _loading = false;
    });
  }

  // ============================================================
  // ГЛАВНАЯ ЛОГИКА — bbox + zoom => clusters + singles
  // ============================================================

  void _onMapChanged(MapCamera camera, bool hasGesture) {
    final zoom = camera.zoom.round();
    final bounds = camera.visibleBounds;

    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final zoomChanged = zoom != _currentZoom;
      final movedFar =
          _lastBounds == null || !_lastBounds!.contains(camera.center);

      if (zoomChanged || movedFar) {
        _currentZoom = zoom;
        _lastBounds = bounds;
        _loadForViewport(bounds, zoom);
      }
    });
  }

  Future<void> _loadForViewport(LatLngBounds b, int zoom) async {
    final cartTotal = context.read<CartProvider>().finalTotal;
    final cp = context.read<CityProvider>();
    try {
      final result = await _viewportLoader.load(
        bounds: b,
        zoom: zoom,
        city: cp.city,
        region: cp.region,
        cartTotal: cartTotal,
      );
      if (!mounted) return;
      if (result != null) {
        setState(() {
          if (result.isPointsResult) {
            _allPoints = result.points!;
            _clusters = [];
            _singles = [];
          } else {
            _clusters = result.clusters;
            _singles = result.singles;
            if (!result.fromCache) {
              _allPoints = [];
            }
          }
        });
      }
    } finally {
      _viewportLoading = false;
    }
  }

  List<PickupPoint> get _filteredListPoints {
    return _listPoints
        .where((p) => _activeProviders.contains(p.provider))
        .toList();
  }

  String _getProviderDaysLabel(String provider) =>
      providerDaysLabel(_allPoints, provider);

  void _selectPoint(PickupPoint point) {
    setState(() => _selectedPoint = point);
  }

  Future<void> _confirmSelection() async {
    final sp = _selectedPoint;
    if (sp == null) return;

    final cart = context.read<CartProvider>();
    final result = await ApiService.post('/api/pickup/select', {
      'point_id': sp.pointId,
      'provider': sp.provider,
      'name': sp.name,
      'address': sp.address,
      'lat': sp.lat,
      'lng': sp.lng,
      'city': context.read<CityProvider>().city,
      'delivery_days': sp.deliveryDays,
      'cart_total': cart.finalTotal,
    });

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'confirmSelection failed: ${result.errorOrNull?.message}',
      );
      showAppleSnackBar(context, 'Ошибка выбора пункта');
      return;
    }

    // Правило 120: попап — актуальные delivery_cost/free_threshold из ответа сервера.
    final data = result.valueOrNull?['data'];
    if (data is Map) {
      final dc =
          (data['delivery_cost_rub'] as num?)?.toDouble() ?? sp.deliveryCost;
      final oc =
          (data['original_cost_rub'] as num?)?.toDouble() ?? sp.originalCost;
      final ft =
          (data['free_threshold_rub'] as num?)?.toDouble() ?? sp.freeThreshold;
      _selectedPoint = PickupPoint(
        id: sp.id,
        pointId: sp.pointId,
        name: sp.name,
        address: sp.address,
        provider: sp.provider,
        lat: sp.lat,
        lng: sp.lng,
        deliveryCost: dc,
        originalCost: oc,
        deliveryDays: sp.deliveryDays,
        isFree: data['is_free'] == true,
        schedule: sp.schedule,
        phone: sp.phone,
        freeThreshold: ft,
      );
    }

    Navigator.pop(context, _selectedPoint);
  }

  void _openCityPicker() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CityPicker(
        onSelect: (city, country) async {
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _goToMyLocation() async {
    // 1. Если координаты уже готовы (предзагрузка) — применяем сразу
    if (_cachedPosition != null) {
      _applyUserLocation(_cachedPosition!);
      return;
    }

    // 2. Иначе — ждём текущий запрос
    setState(() => _isLocating = true);
    _positionFuture ??= GeolocationService.getAccuratePosition();
    final position = await _positionFuture;
    if (!mounted) return;
    setState(() => _isLocating = false);

    if (position == null) {
      showAppleSnackBar(context, 'Не удалось определить местоположение');
      _positionFuture = null;
      return;
    }

    _cachedPosition = position;
    _applyUserLocation(position);
  }

  void _applyUserLocation(Position position) {
    setState(() {
      _userLocation = LatLng(position.latitude, position.longitude);
    });
    _mapController?.move(_userLocation!, 15);
  }

  void _onClusterTap(PickupCluster c) {
    final newZoom = (_currentZoom + 2).clamp(1, 18).toDouble();
    _mapController?.move(LatLng(c.lat, c.lng), newZoom);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.surfaceAlt,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(
                        color: context.colors.brand,
                      ),
                    )
                  : _error != null
                  ? Center(
                      child: Text(
                        _error!,
                        style: TextStyle(color: context.colors.textMuted),
                      ),
                    )
                  : _isMapView
                  ? _buildMapView()
                  : PickupListView(
                      points: _filteredListPoints,
                      total: _total,
                      scrollController: _listScrollController,
                      metaFor: _getMeta,
                      onSelect: _selectPoint,
                      onLoadMore: _loadMore,
                    ),
            ),
            if (_selectedPoint != null)
              PickupPointPopup(
                point: _selectedPoint!,
                meta: _getMeta(_selectedPoint!.provider),
                onConfirm: _confirmSelection,
                onClose: () => setState(() => _selectedPoint = null),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return PickupMapHeader(
      isMapView: _isMapView,
      onMapTap: () => setState(() {
        _isMapView = true;
        _selectedPoint = null;
      }),
      onListTap: () => setState(() {
        _isMapView = false;
        _selectedPoint = null;
      }),
      searchController: _searchController,
      onSearchChanged: (v) {
        setState(() => _searchQuery = v.toLowerCase().trim());
        _searchDebounce?.cancel();
        _searchDebounce = Timer(const Duration(milliseconds: 400), () {
          if (mounted) {
            _loadPoints(search: _searchQuery);
          }
        });
      },
    );
  }

  Widget _buildMapView() {
    return PickupMapView(
      points: _allPoints,
      clusters: _clusters,
      singles: _singles,
      currentZoom: _currentZoom,
      userLocation: _userLocation,
      isLocating: _isLocating,
      viewportLoading: _viewportLoading,
      mapController: _mapController,
      activeProviders: _activeProviders,
      metaFor: _getMeta,
      daysLabelFor: _getProviderDaysLabel,
      onMapReady: (c) {
        _mapController = c;
        _mapReady = true;
        final camera = c.camera;
        _currentZoom = camera.zoom.round();
        _lastBounds = camera.visibleBounds;
        _loadForViewport(camera.visibleBounds, _currentZoom);
      },
      onMapTap: () => setState(() => _selectedPoint = null),
      onMapChanged: _onMapChanged,
      onClusterTap: _onClusterTap,
      onSelectPoint: _selectPoint,
      onOpenCityPicker: _openCityPicker,
      onToggleProvider: (provider) {
        setState(() {
          if (_activeProviders.contains(provider)) {
            _activeProviders.remove(provider);
          } else {
            _activeProviders.add(provider);
          }
        });
      },
      onLocate: _goToMyLocation,
    );
  }
}
