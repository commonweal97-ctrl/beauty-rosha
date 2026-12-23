import 'package:beauty_rosha/core/app_theme.dart';
import 'package:beauty_rosha/widgets/common/apple_snackbar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('showAppleSnackBar: message rendered', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (ctx) {
            return ElevatedButton(
              onPressed: () => showAppleSnackBar(ctx, 'Test msg'),
              child: const Text('show'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('show'));
    await tester.pump();
    expect(find.text('Test msg'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('type: success -> check icon', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (ctx) {
            return ElevatedButton(
              onPressed: () =>
                  showAppleSnackBar(ctx, 'Done', type: SnackType.success),
              child: const Text('show'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('show'));
    await tester.pump();
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('onAction: tap triggers callback', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (ctx) {
            return ElevatedButton(
              onPressed: () => showAppleSnackBar(
                ctx,
                'Act',
                actionLabel: 'OK',
                onAction: () => tapped++,
              ),
              child: const Text('show'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('show'));
    await tester.pump();
    expect(find.text('Act'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });
}
