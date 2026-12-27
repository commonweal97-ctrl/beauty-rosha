import 'package:beauty_rosha/screens/service/widgets/info_card.dart';
import 'package:beauty_rosha/screens/service/widgets/repair_list.dart';
import 'package:material_ui/material_ui.dart';

/// Секция «Ремонт и диагностика» (2 InfoCard + список работ).
class RepairSection extends StatelessWidget {
  /// Создаёт секцию.
  const RepairSection({required this.repairs, super.key});

  /// Список популярных работ: [{'name': ..., 'price': ...}].
  final List<Map<String, dynamic>> repairs;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ремонт и диагностика',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        const Row(
          children: [
            Expanded(
              child: InfoCard(
                title: 'Диагностика',
                subtitle: 'Бесплатная диагностика оборудования.',
                price: 'Бесплатно',
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              child: InfoCard(
                title: 'Ремонтные работы',
                subtitle: 'Замена подшипников, щёток, чистка.',
                price: 'от 700 руб',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        RepairList(repairs: repairs),
      ],
    );
  }
}
