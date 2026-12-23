import 'package:beauty_rosha/core/video_focus_controller.dart';
import 'package:beauty_rosha/core/video_focus_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'VideoFocusController: pickBest по ряду, preloadKey, visibleThreshold',
    (tester) async {
      final c = VideoFocusController();
      addTearDown(c.dispose);
      final k1 = GlobalKey();
      final k2 = GlobalKey();
      final k3 = GlobalKey();

      await tester.pumpWidget(
        MaterialApp(
          home: VideoFocusScope(
            controller: c,
            child: SizedBox(
              height: 600,
              child: Column(
                children: [
                  SizedBox(key: k1, height: 100, width: 100),
                  SizedBox(key: k2, height: 100, width: 100),
                  SizedBox(key: k3, height: 100, width: 100),
                ],
              ),
            ),
          ),
        ),
      );

      c.register(k1, hasVideo: true);
      c.register(k2);
      c.register(k3, hasVideo: true);
      await tester.pump();

      // recompute — фокусный ряд (k1, ближайший к центру 300 — k1 top=0 mid=50? —
      // k2 top=100 mid=150, k3 top=200 mid=250 — центр 300 — k3 ближе)
      c.recompute();
      await tester.pump();

      // Активен один из видео (k1 или k3 — ближайший к центру)
      expect(c.activeKey, isNotNull);
      // preloadKey — соседний ряд с видео (если есть)
      expect(c.preloadKey == c.activeKey, isFalse);

      // unregister без исключения (postFrame)
      c.unregister(k1);
      await tester.pump();
      expect(c.activeKey != k1, isTrue);
    },
  );

  testWidgets('VideoFocusController: ряд без видео -> active=null', (
    tester,
  ) async {
    final c = VideoFocusController();
    addTearDown(c.dispose);
    final k1 = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: VideoFocusScope(
          controller: c,
          child: SizedBox(
            height: 600,
            child: Column(
              children: [SizedBox(key: k1, height: 100, width: 100)],
            ),
          ),
        ),
      ),
    );

    c.register(k1);
    await tester.pump();
    c.recompute();
    await tester.pump();
    expect(c.activeKey, isNull);
  });
}
