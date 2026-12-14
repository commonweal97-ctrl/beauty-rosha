// lib/services/dadata_service.dart
// D-4 (Flutter F-1): Dadata SUGGESTIONS 403 -> свой backend /api/address/suggest (Photon)
// Формат Dadata (value, data.city, data.geo_lat) — код не меняем.
// Токен Dadata убран (правило 79: утечка в APK).
import 'dart:convert';
import 'package:beauty_rosha/config/api_config.dart';
import 'package:beauty_rosha/core/json_utils.dart';
import 'package:http/http.dart' as http;

/// Подсказки адресов через Dadata (GET /api/address/suggest).
class DadataService {
  static const _path = '/api/address/suggest';

  static http.Client? _client;

  /// DI-seam для тестов (MockClient). Правило 114: runWithClient не подходит
  /// (статические вызовы http.get внутри suggest).
  // ignore: use_setters_to_change_properties — static setter нельзя в Dart
  static void setClient(http.Client? client) {
    _client = client;
  }

  /// Сброс DI-seam (для тестов).
  static void resetClient() {
    _client = null;
  }

  /// Подсказки адресов по строке.
  static Future<List<Map<String, dynamic>>> suggest(String query) async {
    if (query.length < 3) return [];

    try {
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}$_path',
      ).replace(queryParameters: {'q': query});
      final response = await (_client ?? http.Client())
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data =
            asMap(jsonDecode(response.body)) ?? const <String, dynamic>{};
        final items = asList<dynamic>(data['data']) ?? [];
        return items.map((s) {
          final sMap = asMap(s) ?? const <String, dynamic>{};
          final d = asMap(sMap['data']) ?? const <String, dynamic>{};
          return {
            'value': (sMap['value'] ?? sMap['display'] ?? '').toString(),
            'city': (d['city'] ?? sMap['city'] ?? '').toString(),
            'lat': d['geo_lat']?.toString(),
            'lon': d['geo_lon']?.toString(),
          };
        }).toList();
      }
    } on Exception catch (_) {}
    return [];
  }
}
