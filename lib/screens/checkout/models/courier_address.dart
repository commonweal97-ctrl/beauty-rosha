// lib/screens/checkout/models/courier_address.dart
// Парсинг адреса курьера (деньги, правило 120: сервер — источник).
// НЕ фильтрует регион — сервер отклонит COURIER_ZONE (CourierZoneService).
import 'package:geocoding/geocoding.dart';

/// Парсинг адреса курьера: Placemark / suggestion → строка + координаты.
class CourierAddress {
  const CourierAddress._();

  /// Placemark → строка адреса (город + улица + дом).
  /// Регион НЕ проверяется (правило 120: сервер — источник зоны).
  static String fromPlacemark(Placemark p) {
    final city = p.locality ?? p.administrativeArea ?? '';
    if (city.isEmpty) return '';

    final street = p.street ?? '';
    final house = p.subThoroughfare ?? '';

    String address;
    if (house.isNotEmpty && street.contains(house)) {
      address = street;
    } else if (street.isNotEmpty && house.isNotEmpty) {
      address = '$street, $house';
    } else {
      address = street.isNotEmpty ? street : house;
    }
    if (address.isEmpty) return '';

    final cityPrefix = city.toLowerCase() == 'брянск' ? 'г Брянск' : city;
    return '$cityPrefix, $address';
  }

  /// suggestion.value → строка адреса.
  static String fromSuggestion(Map<String, dynamic> suggestion) =>
      (suggestion['value'] as String?) ?? '';

  /// suggestion → координаты (lat/lon) или null.
  static ({double? lat, double? lon})? coordsFromSuggestion(
    Map<String, dynamic> suggestion,
  ) {
    final lat = double.tryParse(suggestion['lat']?.toString() ?? '');
    final lon = double.tryParse(suggestion['lon']?.toString() ?? '');
    if (lat == null || lon == null) return null;
    return (lat: lat, lon: lon);
  }

  /// Валидность текста (длина >= 5). Регион НЕ проверяется (правило 120).
  static bool isValidText(String address) => address.trim().length >= 5;
}
