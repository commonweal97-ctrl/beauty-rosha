import 'package:beauty_rosha/core/json_utils.dart';

/// Магазин/склад (самовывоз, сроки хранения).
class Store {
  /// Создаёт магазин.
  const Store({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.workHours,
    required this.lat,
    required this.lon,
    required this.storageDays,
    required this.pickupDate,
  });

  /// Парсит из JSON (`id`, `address`, `lat`, `lon`, `work_hours`).
  factory Store.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0;
      return 0;
    }

    return Store(
      id: asInt(json['id']) ?? int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      workHours: json['work_hours']?.toString() ?? '',
      lat: parseDouble(json['lat']),
      lon: parseDouble(json['lng'] ?? json['lon']),
      storageDays: asInt(json['storage_days']) ?? 3,
      pickupDate: json['pickup_date']?.toString() ?? '',
    );
  }

  /// ID.
  final int id;

  /// Название.
  final String name;

  /// Адрес.
  final String address;

  /// Телефон.
  final String phone;

  /// Часы работы.
  final String workHours;

  /// Широта.
  final double lat;

  /// Долгота.
  final double lon;

  /// Срок хранения, дней.
  final int storageDays;

  /// Дата самовывоза.
  final String pickupDate;

  /// Дата самовывоза приходит с сервера (pickup_date).
  /// Фронт — приёмник: никакой собственной логики cutoff.
  String get pickupDateLabel {
    if (pickupDate.isNotEmpty) return pickupDate;
    return '';
  }
}
