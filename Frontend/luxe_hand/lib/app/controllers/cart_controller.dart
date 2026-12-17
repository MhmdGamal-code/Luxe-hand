import 'package:get/get.dart';

import '../data/models/product.dart';

class CartLine {
  const CartLine({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  CartLine withQuantity(int value) => CartLine(product: product, quantity: value);
}

class CartController extends GetxController {
  final RxMap<String, CartLine> lines = <String, CartLine>{}.obs;

  int get itemCount => lines.values.fold(0, (total, line) => total + line.quantity);
  double get subtotal => lines.values.fold(0, (total, line) => total + line.product.price * line.quantity);

  void add(Product product) {
    final existing = lines[product.id];
    final nextQuantity = (existing?.quantity ?? 0) + 1;
    if (nextQuantity > product.stock) {
      Get.snackbar('الكمية غير متاحة', 'لا توجد كمية إضافية متوفرة حالياً.');
      return;
    }
    lines[product.id] = CartLine(product: product, quantity: nextQuantity);
    Get.snackbar('أضيف إلى السلة', product.nameAr, snackPosition: SnackPosition.BOTTOM, duration: const Duration(seconds: 2));
  }

  void increment(String productId) {
    final line = lines[productId];
    if (line == null) return;
    if (line.quantity >= line.product.stock) {
      Get.snackbar('الكمية غير متاحة', 'لا توجد كمية إضافية متوفرة حالياً.');
      return;
    }
    lines[productId] = line.withQuantity(line.quantity + 1);
  }

  void decrement(String productId) {
    final line = lines[productId];
    if (line == null) return;
    if (line.quantity <= 1) {
      lines.remove(productId);
    } else {
      lines[productId] = line.withQuantity(line.quantity - 1);
    }
  }

  void remove(String productId) => lines.remove(productId);
  void clear() => lines.clear();
}
