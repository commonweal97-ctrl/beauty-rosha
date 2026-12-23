import 'dart:async';

import 'package:beauty_rosha/core/adaptive_grid.dart';
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/models/product.dart';
import 'package:beauty_rosha/providers/wishlist_provider.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/product_card.dart';
import 'package:flutter/services.dart';
// lib/screens/profile/viewed_products_screen.dart
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// История просмотренных товаров.
class ViewedProductsScreen extends StatefulWidget {
  /// Создаёт [ViewedProductsScreen].
  const ViewedProductsScreen({super.key});

  @override
  State<ViewedProductsScreen> createState() => _ViewedProductsScreenState();
}

class _ViewedProductsScreenState extends State<ViewedProductsScreen> {
  static const _logTag = 'ViewedProductsScreen';

  List<Product> _products = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _page = 1;
  bool _initialLoad = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 400) {
      _loadProducts();
    }
  }

  Future<void> _loadProducts() async {
    if (_isLoading || !_hasMore) return;
    if (!_initialLoad && !_hasMore) return;

    setState(() => _isLoading = true);

    final result = await ApiService.get(
      '/api/products/viewed',
      queryParams: {'page': _page.toString(), 'limit': '24'},
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadProducts(page=$_page) failed: '
        '${result.errorOrNull?.message}',
      );
      setState(() {
        _hasMore = false;
        _isLoading = false;
        _initialLoad = false;
      });
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() {
        _hasMore = false;
        _isLoading = false;
        _initialLoad = false;
      });
      return;
    }

    final productsRaw = data['products'];
    final products = productsRaw is List
        ? productsRaw
              .whereType<Map<String, dynamic>>()
              .map(Product.fromJson)
              .toList()
        : <Product>[];

    final ids = products.map((p) => p.id).toList();
    if (ids.isNotEmpty) {
      unawaited(context.read<WishlistProvider>().checkBatch(ids));
    }

    if (!mounted) return;

    setState(() {
      if (_page == 1) {
        _products = products;
      } else {
        _products.addAll(products);
      }
      _hasMore = asBool(data['has_more']) ?? false;
      if (_hasMore) _page++;
      _isLoading = false;
      _initialLoad = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: context.colors.surface,
      appBar: AppBar(
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Недавно смотрели',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        backgroundColor: context.colors.brand,
        elevation: 0,
      ),
      body: _isLoading && _products.isEmpty
          ? Center(
              child: CircularProgressIndicator(color: context.colors.brand),
            )
          : _products.isEmpty
          ? Center(
              child: Text(
                'Нет просмотренных товаров',
                style: TextStyle(color: context.colors.textMuted, fontSize: 16),
              ),
            )
          : GridView.builder(
              controller: _scrollController,
              padding: EdgeInsets.only(
                top: 12,
                left: 1,
                right: 1,
                bottom: bottomPadding + 20,
              ),
              gridDelegate: const AdaptiveProductGridDelegate(),
              itemCount: _products.length + (_hasMore ? 4 : 0),
              itemBuilder: (context, index) {
                if (index >= _products.length) {
                  return const ProductCardSkeleton();
                }
                return ProductCard(product: _products[index]);
              },
            ),
    );
  }
}
