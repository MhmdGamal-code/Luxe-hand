import 'package:get/get.dart';

import '../data/models/cart.dart';
import '../data/models/product.dart';
import '../data/repositories/cart_repository.dart';
import '../data/services/api_client.dart';

class CartController extends GetxController {
  CartController(this._repository, {required bool Function() isAuthenticated}) : _isAuthenticated = isAuthenticated;

  final CartRepository _repository;
  final bool Function() _isAuthenticated;
  final RxMap<String, CartLine> lines = <String, CartLine>{}.obs;
  final RxBool isLoading = false.obs;
  final RxBool isMutating = false.obs;
  final RxString errorCode = ''.obs;
  final RxDouble _subtotal = 0.0.obs;

  int get itemCount => lines.values.fold(0, (total, line) => total + line.quantity);
  double get subtotal => _subtotal.value;

  Future<void> load() async {
    if (!_isAuthenticated()) {
      resetLocal();
      return;
    }
    isLoading.value = true;
    errorCode.value = '';
    try {
      _apply(await _repository.getCart());
    } on ApiException catch (error) {
      errorCode.value = error.code;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> add(Product product) async {
    if (!_requireAuthentication()) return;
    final success = await _mutate(() => _repository.addItem(product.id));
    if (success) {
      Get.snackbar('أضيف إلى السلة', product.nameAr, snackPosition: SnackPosition.BOTTOM, duration: const Duration(seconds: 2));
    }
  }

  Future<void> increment(String productId) async {
    final line = lines[productId];
    if (line == null || !_requireAuthentication()) return;
    if (line.quantity >= line.product.stock) {
      Get.snackbar('الكمية غير متاحة', 'لا توجد كمية إضافية متوفرة حالياً.');
      return;
    }
    await _mutate(() => _repository.setQuantity(productId, line.quantity + 1));
  }

  Future<void> decrement(String productId) async {
    final line = lines[productId];
    if (line == null || !_requireAuthentication()) return;
    if (line.quantity <= 1) {
      await remove(productId);
      return;
    }
    await _mutate(() => _repository.setQuantity(productId, line.quantity - 1));
  }

  Future<void> remove(String productId) async {
    if (!_requireAuthentication()) return;
    await _mutate(() => _repository.removeItem(productId));
  }

  Future<void> clear() async {
    if (lines.isEmpty || !_requireAuthentication()) return;
    await _mutate(_repository.clearCart);
  }

  Future<Map<String, dynamic>?> createOrder({required Map<String, String> address, required String paymentMethod}) async {
    if (!_requireAuthentication() || lines.isEmpty || isMutating.value) return null;
    isMutating.value = true;
    errorCode.value = '';
    try {
      final order = await _repository.createOrder(address: address, paymentMethod: paymentMethod);
      _apply(const CartSnapshot(id: null, lines: [], subtotal: 0));
      return order;
    } on ApiException catch (error) {
      errorCode.value = error.code;
      _showError(error);
      return null;
    } finally {
      isMutating.value = false;
    }
  }

  void resetLocal() {
    lines.clear();
    _subtotal.value = 0;
    errorCode.value = '';
  }

  Future<bool> _mutate(Future<CartSnapshot> Function() operation) async {
    if (isMutating.value) return false;
    isMutating.value = true;
    errorCode.value = '';
    try {
      _apply(await operation());
      return true;
    } on ApiException catch (error) {
      errorCode.value = error.code;
      _showError(error);
      return false;
    } finally {
      isMutating.value = false;
    }
  }

  bool _requireAuthentication() {
    if (_isAuthenticated()) return true;
    Get.snackbar('سجّل الدخول أولاً', 'احفظ سلتك وواصل الطلب بعد تسجيل الدخول.');
    Get.toNamed('/login');
    return false;
  }

  void _apply(CartSnapshot snapshot) {
    lines.assignAll({for (final line in snapshot.lines) line.product.id: line});
    _subtotal.value = snapshot.subtotal;
  }

  void _showError(ApiException error) {
    final message = switch (error.code) {
      'INSUFFICIENT_STOCK' || 'CART_REQUIRES_UPDATE' => 'تغيّرت الكمية المتاحة. حدّث السلة ثم حاول مجدداً.',
      'AUTH_REQUIRED' || 'INVALID_REFRESH_TOKEN' => 'انتهت جلستك. سجّل الدخول مرة أخرى.',
      _ => 'تعذّر حفظ التغيير. تحقق من الاتصال ثم أعد المحاولة.',
    };
    Get.snackbar('تعذر تحديث السلة', message, snackPosition: SnackPosition.BOTTOM);
  }
}
