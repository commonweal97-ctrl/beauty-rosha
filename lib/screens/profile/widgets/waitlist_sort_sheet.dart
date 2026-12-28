import 'package:beauty_rosha/core/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Показывает шторку выбора сортировки листа ожидания.
Future<void> showWaitlistSortSheet({
  required BuildContext context,
  required String currentSort,
  required List<Map<String, String>> options,
  required ValueChanged<String> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Сортировка',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          ...options.map(
            (s) => GestureDetector(
              onTap: () {
                Navigator.pop(ctx);
                onSelected(s['key']!);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: currentSort == s['key']
                      ? context.colors.brandLight
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Text(
                      s['label']!,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: currentSort == s['key']
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: currentSort == s['key']
                            ? context.colors.brand
                            : context.colors.textPrimary,
                      ),
                    ),
                    if (currentSort == s['key']) const Spacer(),
                    if (currentSort == s['key'])
                      Icon(Icons.check, color: context.colors.brand, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
