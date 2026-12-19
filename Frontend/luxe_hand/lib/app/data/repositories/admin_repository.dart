import '../services/api_client.dart';

class AdminRepository {
  AdminRepository(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> getDashboard() async {
    final data = (await _api.get('/admin/dashboard', authenticated: true))['data'];
    if (data is! Map<String, dynamic>) throw const ApiException('INVALID_RESPONSE', 'Unexpected dashboard response.');
    return data;
  }

  Future<List<Map<String, dynamic>>> getOrders() async {
    final data = (await _api.get('/admin/orders?limit=50', authenticated: true))['data'];
    if (data is! List) throw const ApiException('INVALID_RESPONSE', 'Unexpected orders response.');
    return data.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<Map<String, dynamic>> updateOrderStatus(String orderId, String status) async {
    final data = (await _api.patch(
      '/admin/orders/$orderId/status',
      body: {'status': status},
      authenticated: true,
    ))['data'];
    if (data is! Map<String, dynamic>) throw const ApiException('INVALID_RESPONSE', 'Unexpected order response.');
    return data;
  }
}
