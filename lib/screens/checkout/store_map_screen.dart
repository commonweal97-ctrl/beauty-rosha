// lib/screens/checkout/store_map_screen.dart
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/models/store.dart';
import 'package:beauty_rosha/services/store_service.dart';
import 'package:beauty_rosha/widgets/common/base_map.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

part 'store_map/store_map_popup.dart';
part 'store_map/store_map_views.dart';

/// Экран выбора магазина на карте.
class StoreMapScreen extends StatefulWidget {
  /// Создаёт экран.
  const StoreMapScreen({super.key, this.selectedStore});

  /// Предвыбранный магазин (если открыт из деталей заказа).
  final Store? selectedStore;

  @override
  State<StoreMapScreen> createState() => _StoreMapScreenState();
}

class _StoreMapScreenState extends State<StoreMapScreen> {
  bool _isMapView = true;
  Store? _selectedStore;
  MapController? _mapController;

  List<Store> _stores = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStores();
  }

  Future<void> _loadStores() async {
    try {
      final stores = await StoreService.getStores();
      if (mounted) {
        setState(() {
          _stores = stores;
          _isLoading = false;
          _error = null;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Не удалось загрузить магазины';
        });
      }
    }
  }

  void _retryLoad() {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    _loadStores();
  }

  void _showMapTab() {
    setState(() {
      _isMapView = true;
      _selectedStore = null;
    });
  }

  void _showListTab() {
    setState(() {
      _isMapView = false;
      _selectedStore = null;
    });
  }

  void _selectStore(Store store) => setState(() => _selectedStore = store);

  void _clearSelectedStore() => setState(() => _selectedStore = null);

  @override
  Widget build(BuildContext context) => _buildStoreMapView(context);
}
