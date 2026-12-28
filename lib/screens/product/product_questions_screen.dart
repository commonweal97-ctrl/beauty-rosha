import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/app_logger.dart';
import 'package:beauty_rosha/screens/product/widgets/ask_question_sheet.dart';
import 'package:beauty_rosha/screens/product/widgets/product_question_card.dart';
import 'package:beauty_rosha/screens/product/widgets/product_questions_empty.dart';
import 'package:beauty_rosha/screens/product/widgets/product_questions_header.dart';
import 'package:beauty_rosha/services/api_service.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:beauty_rosha/widgets/scroll_to_top_button.dart';
import 'package:flutter/services.dart';
// lib/screens/product/product_questions_screen.dart
import 'package:material_ui/material_ui.dart';

/// Экран вопросов о товаре.
class ProductQuestionsScreen extends StatefulWidget {
  /// Создаёт экран.
  const ProductQuestionsScreen({
    required this.productId,
    required this.productName,
    super.key,
    this.initialQuestionCount = 0,
  });

  /// ID товара.
  final int productId;

  /// Название товара.
  final String productName;

  /// Начальное количество вопросов.
  final int initialQuestionCount;

  @override
  State<ProductQuestionsScreen> createState() => _ProductQuestionsScreenState();
}

class _ProductQuestionsScreenState extends State<ProductQuestionsScreen> {
  static const _logTag = 'ProductQuestionsScreen';

  List<Map<String, dynamic>> _questions = [];
  bool _isLoading = false;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadQuestions();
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
        _scrollController.position.maxScrollExtent - 200) {
      _loadQuestions();
    }
  }

  Future<void> _loadQuestions({bool refresh = false}) async {
    if (_isLoading) return;
    if (!_hasMore && !refresh) return;

    if (refresh) {
      _hasMore = true;
      _questions = [];
    }

    setState(() => _isLoading = true);

    final result = await ApiService.get(
      '/api/questions/product',
      queryParams: {'product_id': widget.productId.toString()},
    );

    if (!mounted) return;

    if (result.isFailure) {
      AppLogger.warning(
        _logTag,
        'loadQuestions failed: ${result.errorOrNull?.message}',
      );
      setState(() {
        _questions = [];
        _hasMore = false;
        _isLoading = false;
      });
      return;
    }

    final data = result.valueOrNull?['data'];
    if (data is! Map) {
      setState(() {
        _questions = [];
        _hasMore = false;
        _isLoading = false;
      });
      return;
    }

    final itemsRaw = data['questions'];
    final items = itemsRaw is List
        ? itemsRaw.whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];

    setState(() {
      _questions = items;
      _hasMore = false;
      _isLoading = false;
    });
  }

  void _showAskQuestionDialog() {
    showAskProductQuestionSheet(
      context: context,
      productId: widget.productId,
      productName: widget.productName,
      onQuestionSent: () {
        if (!mounted) return;
        showAppleSnackBar(
          context,
          'Вопрос отправлен!',
          type: SnackType.success,
        );
        unawaited(_loadQuestions(refresh: true));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final questionCount = _questions.isNotEmpty
        ? _questions.length
        : widget.initialQuestionCount;

    /// 🔥 AnnotatedRegion перебивает родительский экран и гарантирует,
    /// что иконки статус-бара будут тёмными на светлом фоне.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: isDark
            ? const Color(0xFF1E1E1E)
            : Colors.white,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: Stack(
          children: [
            Positioned.fill(
              child: Column(
                children: [
                  SizedBox(height: topPadding + 100),
                  Expanded(
                    child: _isLoading && _questions.isEmpty
                        ? Center(
                            child: CircularProgressIndicator(
                              color: context.colors.brand,
                            ),
                          )
                        : _questions.isEmpty
                        ? const ProductQuestionsEmpty()
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(0, 20, 0, 100),
                            itemCount: _questions.length + (_hasMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= _questions.length) {
                                _loadQuestions();
                                return Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: context.colors.brand,
                                    ),
                                  ),
                                );
                              }

                              return ProductQuestionCard(
                                question: _questions[index],
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ProductQuestionsHeader(
                topPadding: topPadding,
                questionCount: questionCount,
                onBack: () => Navigator.pop(context),
                onAsk: _showAskQuestionDialog,
              ),
            ),
            Positioned(
              bottom: bottomPadding + 20,
              right: 40,
              child: ScrollToTopButton(scrollController: _scrollController),
            ),
          ],
        ),
      ),
    );
  }
}
