import 'dart:async';

import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/service/widgets/service_card.dart';
import 'package:material_ui/material_ui.dart';

/// Карусель услуг заточки (PageView по 2 карточки, автопрокрутка 3с).
class SharpeningCarousel extends StatefulWidget {
  /// Создаёт карусель.
  const SharpeningCarousel({required this.items, super.key});

  /// Список услуг: [{'name': ..., 'price': ...}].
  final List<Map<String, dynamic>> items;

  @override
  State<SharpeningCarousel> createState() => _SharpeningCarouselState();
}

class _SharpeningCarouselState extends State<SharpeningCarousel>
    with SingleTickerProviderStateMixin {
  AnimationController? _animController;
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pageController = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startAutoScroll();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animController?.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    Future.doWhile(() async {
      await Future<void>.delayed(const Duration(seconds: 3));
      if (!mounted || _animController == null) return false;
      if (!_pageController.hasClients) return true;

      final totalPages = (widget.items.length / 2).ceil();
      if (totalPages <= 1) return false;

      final nextPage = (_currentPage + 1) % totalPages;
      _animController!.forward(from: 0);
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
      return true;
    });
  }

  String _name(int i) => widget.items[i]['name'] as String;

  int _price(int i) => widget.items[i]['price'] as int;

  @override
  Widget build(BuildContext context) {
    final totalPages = (widget.items.length / 2).ceil();
    if (_animController == null) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Заточка инструмента',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (page) {
              setState(() => _currentPage = page);
              _animController!.forward(from: 0);
            },
            itemCount: totalPages,
            itemBuilder: (context, pageIndex) {
              final firstIndex = pageIndex * 2;
              final secondIndex = firstIndex + 1;

              return AnimatedBuilder(
                animation: _animController!,
                builder: (context, child) {
                  return Row(
                    children: [
                      Expanded(
                        child: Transform.scale(
                          scale: 1.0 + (_animController!.value * 0.03),
                          child: Opacity(
                            opacity: 0.85 + (_animController!.value * 0.15),
                            child: ServiceCard(
                              name: _name(firstIndex),
                              price: _price(firstIndex),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: secondIndex < widget.items.length
                            ? Transform.scale(
                                scale: 1.0 + (_animController!.value * 0.03),
                                child: Opacity(
                                  opacity:
                                      0.85 + (_animController!.value * 0.15),
                                  child: ServiceCard(
                                    name: _name(secondIndex),
                                    price: _price(secondIndex),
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
    );
  }
}
