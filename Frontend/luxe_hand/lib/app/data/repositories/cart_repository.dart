import '../models/cart.dart';
import '../services/api_client.dart';

class CartRepository {
  CartRepository(this._api);

  final ApiClient _api;

  Future<CartSnapshot> getCart() async => _snapshot(await _api.get('/cart', authenticated: true));

  Future<CartSnapshot> addItem(String productId, {int quantity = 1}) async => _snapshot(
        await _api.post('/cart/items', body: {'productId': productId, 'quantity': quantity}, authenticated: true),
      );

  Future<CartSnapshot> setQuantity(String productId, int quantity) async => _snapshot(
        await _api.patch('/cart/items/$productId', body: {'quantity': quantity}, authenticated: true),
      );

  Future<CartSnapshot> removeItem(String productId) async => _snapshot(
        await _api.delete('/cart/items/$productId', authenticated: true),
      );

  Future<CartSnapshot> clearCart() async => _snapshot(await _api.delete('/cart', authenticated: true));

  Future<Map<String, dynamic>> createOrder({required Map<String, String> address, required String paymentMethod}) async {
    final payload = await _api.post(
      '/orders',
      body: {'address': address, 'paymentMethod': paymentMethod},
      authenticated: true,
    );
    final data = payload['data'];
    if (data is! Map<String, dynamic>) throw const ApiException('INVALID_RESPONSE', 'Unexpected response from service.');
    return data;
  }

  CartSnapshot _snapshot(Map<String, dynamic> payload) {
    final data = payload['data'];
    if (data is! Map<String, dynamic>) throw const ApiException('INVALID_RESPONSE', 'Unexpected cart response from service.');
    return CartSnapshot.fromJson(data);
  }
}
