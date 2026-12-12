// lib/models/pickup_point.dart
//
// Контракт GET /api/pickup/points (FLUTTER.md 2.3):
// id, point_id, name, address, provider, lat, lng, delivery_cost_rub
// (fallback delivery_cost), original_cost_rub, delivery_days, is_free,
// schedule, phone, free_threshold_rub.
//
// Единая типизированная точка вместо inline PickupPoint в pickup_map_screen.
class PickupPoint {
  final String id;
  final String pointId;
  final String name;
  final String address;
  final String provider;
  final double lat;
  final double lng;
  final double deliveryCost;
  final double originalCost;
  final String deliveryDays;
  final bool isFree;
  final String schedule;
  final String phone;
  final double freeThreshold;

  const PickupPoint({
    required this.id,
    required this.pointId,
    required this.name,
    required this.address,
    required this.provider,
    required this.lat,
    required this.lng,
    required this.deliveryCost,
    required this.originalCost,
    required this.deliveryDays,
    required this.isFree,
    this.schedule = '',
    this.phone = '',
    this.freeThreshold = 5000,
  });

  factory PickupPoint.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0;
      return 0;
    }

    final idRaw = json['id'] ?? json['point_id'];
    final pointIdRaw = json['point_id'] ?? json['id'];

    return PickupPoint(
      id: idRaw?.toString() ?? '',
      pointId: pointIdRaw?.toString() ?? '',
      name: (json['name'] ?? json['point_name'] ?? '').toString(),
      address: (json['address'] ?? json['point_address'] ?? '').toString(),
      provider: (json['provider'] ?? '').toString(),
      lat: parseDouble(json['lat']),
      lng: parseDouble(json['lng']),
      deliveryCost: parseDouble(
        json['delivery_cost_rub'] ?? json['delivery_cost'],
      ),
      originalCost: parseDouble(
        json['original_cost_rub'] ??
            json['original_cost'] ??
            json['delivery_cost_rub'] ??
            0,
      ),
      deliveryDays: (json['delivery_days'] ?? '').toString(),
      isFree: json['is_free'] == true,
      schedule: (json['schedule'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      freeThreshold: json['free_threshold_rub'] != null
          ? parseDouble(json['free_threshold_rub'])
          : (json['free_threshold'] != null
                ? parseDouble(json['free_threshold'])
                : 5000),
    );
  }
}
