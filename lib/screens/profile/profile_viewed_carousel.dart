// lib/screens/profile/profile_viewed_carousel.dart
import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Автопрокрутка карусели «Недавно смотрели» с паузой при касании.
class ProfileViewedCarousel {
  /// Создаёт контроллер карусели.
  ProfileViewedCarousel({required this.isMounted, required this.itemCount}) {
    pageController = PageController(viewportFraction: 0.5);
    pageController.addListener(_onPageScroll);
  }

  /// Проверка, что экран ещё смонтирован.
  final bool Function() isMounted;

  /// Текущее количество товаров в ленте.
  final int Function() itemCount;

  /// Контроллер горизонтальной ленты.
  late final PageController pageController;

  Timer? _timer;
  bool _autoScrollEnabled = true;
  bool _autoScrollPaused = false;
  bool _userInteracting = false;

  void _onPageScroll() {
    if (!isMounted()) return;
    final isUserScrolling = pageController.position.isScrollingNotifier.value;
    if (isUserScrolling && !_userInteracting) {
      _userInteracting = true;
      pause();
    }
  }

  /// Запускает периодическую автопрокрутку.
  void start() {
    _timer?.cancel();

    if (itemCount() <= 2) {
      _autoScrollEnabled = false;
      return;
    }

    _autoScrollEnabled = true;
    _autoScrollPaused = false;

    _timer = Timer.periodic(const Duration(milliseconds: 1500), (timer) {
      if (!isMounted() ||
          !_autoScrollEnabled ||
          _autoScrollPaused ||
          _userInteracting) {
        return;
      }
      if (!pageController.hasClients) {
        return;
      }

      final currentPage = (pageController.page ?? 0).round();
      var nextPage = currentPage + 1;
      if (nextPage >= itemCount()) nextPage = 0;

      pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  /// Ставит автопрокрутку на паузу после касания.
  void pause() {
    _autoScrollPaused = true;
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 4), () {
      if (isMounted()) {
        _userInteracting = false;
        _autoScrollPaused = false;
        start();
      }
    });
  }

  /// Сбрасывает ленту к началу и запускает автопрокрутку.
  void reset() {
    _timer?.cancel();
    _autoScrollPaused = false;
    _userInteracting = false;
    if (pageController.hasClients) {
      pageController.jumpToPage(0);
    }
    start();
  }

  /// Реакция на касание ленты пользователем.
  void onPanDown() {
    _userInteracting = true;
    pause();
  }

  /// Останавливает таймер и освобождает контроллер.
  void dispose() {
    _timer?.cancel();
    pageController.dispose();
  }
}
