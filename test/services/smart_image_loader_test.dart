import 'package:beauty_rosha/services/smart_image_loader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    SmartImageLoader.fetchOverride = null;
    SmartImageLoader.loadOverride = null;
    SmartImageLoader().reset();
  });

  test(
    'очередь не зависает при maxConcurrent: все load() завершаются',
    () async {
      final loader = SmartImageLoader();
      loader.reset();
      var active = 0;
      var peak = 0;
      SmartImageLoader.fetchOverride = (url) async {
        active++;
        peak = active > peak ? active : peak;
        await Future<void>.delayed(const Duration(milliseconds: 40));
        active--;
      };

      final urls = List<String>.generate(
        SmartImageLoader.maxConcurrent + 3,
        (i) => '/assets/img/test/$i.webp',
      );

      await Future.wait(
        urls.map(loader.load),
      ).timeout(const Duration(seconds: 5));

      expect(urls.every(loader.isLoaded), isTrue);
      expect(peak, SmartImageLoader.maxConcurrent);
    },
  );
}
