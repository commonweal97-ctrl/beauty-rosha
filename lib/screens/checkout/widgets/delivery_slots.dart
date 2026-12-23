import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:beauty_rosha/services/delivery_service.dart';
// lib/screens/checkout/widgets/delivery_slots.dart
import 'package:material_ui/material_ui.dart';

/// Слоты доставки (дата/время).
class DeliverySlots extends StatefulWidget {
  /// Создаёт слоты.
  const DeliverySlots({
    required this.onSlotSelected,
    super.key,
    this.deliveryCost = 0,
    this.isFree = true,
  });

  /// Колбэк выбора (дата, время).
  final void Function(String date, String time) onSlotSelected;

  /// Стоимость доставки, RUB.
  final double deliveryCost;

  /// Бесплатно.
  final bool isFree;

  @override
  State<DeliverySlots> createState() => _DeliverySlotsState();
}

class _DeliverySlotsState extends State<DeliverySlots> {
  // Готовое расписание с сервера:
  // [{value, display, chip_label, full_label, is_today, slots:[...]}]
  List<Map<String, dynamic>> _dates = [];
  List<String> _availableTimes = [];
  String? _selectedDate;
  String? _selectedTime;
  bool _loadingDates = true;

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    final dates = await DeliveryService.courierSlots();

    if (!mounted) return;

    if (dates.isEmpty) {
      setState(() {
        _dates = [];
        _availableTimes = [];
        _loadingDates = false;
      });
      return;
    }

    _dates = dates;
    _loadingDates = false;
    _selectedDate = _dates[0]['value'] as String;
    _applyTimesForDate(_selectedDate!, notify: false);
    setState(() {});
  }

  void _applyTimesForDate(String dateValue, {bool notify = true}) {
    final date = _dates.firstWhere(
      (d) => d['value'] == dateValue,
      orElse: () => <String, dynamic>{'slots': <String>[]},
    );
    final slots = asList<String>(date['slots']) ?? [];
    _availableTimes = slots;
    _selectedTime = slots.isNotEmpty ? slots.first : null;

    if (notify) setState(() {});
    if (_selectedTime != null) {
      widget.onSlotSelected(_selectedDate!, _selectedTime!);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingDates) {
      return Center(
        child: CircularProgressIndicator(color: context.colors.brand),
      );
    }

    if (_dates.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.error.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'Доставка недоступна в ближайшие 7 дней',
          textAlign: TextAlign.center,
          style: TextStyle(color: context.colors.brand),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Заголовок с датой и временем
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Доставим ',
                  style: TextStyle(
                    fontSize: 14,
                    color: context.colors.textPrimary,
                  ),
                ),
                TextSpan(
                  text: _getSelectedDateLabel(),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.colors.brand,
                  ),
                ),
                TextSpan(
                  text: ' с ',
                  style: TextStyle(
                    fontSize: 14,
                    color: context.colors.textPrimary,
                  ),
                ),
                TextSpan(
                  text: (_selectedTime ?? '').replaceAll('-', ' до '),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.colors.brand,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Даты
        Text(
          'Дата',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.colors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: _dates
                .map(
                  (d) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedDate = d['value'] as String);
                        _applyTimesForDate(_selectedDate!);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedDate == d['value']
                              ? context.colors.brandLight
                              : context.colors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _selectedDate == d['value']
                                ? context.colors.brand
                                : context.colors.border,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          d['chip_label'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _selectedDate == d['value']
                                ? context.colors.brand
                                : context.colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),

        const SizedBox(height: 12),

        // Время
        Text(
          'Время',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.colors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        if (_availableTimes.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.colors.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'На выбранную дату нет доступных интервалов',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: context.colors.brand),
            ),
          )
        else
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _availableTimes
                  .map(
                    (t) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selectedTime = t);
                          widget.onSlotSelected(_selectedDate!, _selectedTime!);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedTime == t
                                ? context.colors.brandLight
                                : context.colors.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _selectedTime == t
                                  ? context.colors.brand
                                  : context.colors.border,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            t.replaceAll('-', ' до '),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _selectedTime == t
                                  ? context.colors.brand
                                  : context.colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }

  String _getSelectedDateLabel() {
    if (_selectedDate == null) return '';
    final date = _dates.firstWhere(
      (d) => d['value'] == _selectedDate,
      orElse: () => <String, dynamic>{'full_label': ''},
    );
    return (date['full_label'] ?? '') as String;
  }
}
