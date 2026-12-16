// lib/core/pickup_urls.dart

/// SSOT-билдер URL `/api/pickup/points` (список/пагинация/bbox).
String pickupPointsUrl({
  String? city,
  String? region,
  String? bbox,
  int? limit,
  int? offset,
  num? cartTotal,
  String? search,
}) {
  final q = <String>[
    if (city != null) 'city=$city',
    if (region != null && region.isNotEmpty)
      'region=${Uri.encodeComponent(region)}',
    if (bbox != null) 'bbox=$bbox',
    if (limit != null) 'limit=$limit',
    if (offset != null) 'offset=$offset',
    if (cartTotal != null) 'cart_total=$cartTotal',
    if (search != null && search.trim().isNotEmpty)
      'search=${Uri.encodeComponent(search.trim())}',
  ];
  return '/api/pickup/points?${q.join('&')}';
}

/// SSOT-билдер URL `/api/pickup/clusters`.
String pickupClustersUrl({
  required String city,
  required String bbox,
  required int zoom,
  String? region,
  num? cartTotal,
}) {
  final q = <String>[
    'bbox=$bbox',
    'zoom=$zoom',
    'city=$city',
    if (region != null && region.isNotEmpty)
      'region=${Uri.encodeComponent(region)}',
    if (cartTotal != null) 'cart_total=$cartTotal',
  ];
  return '/api/pickup/clusters?${q.join('&')}';
}
