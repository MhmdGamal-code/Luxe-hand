import 'product.dart';

class CartLine {
  const CartLine({required this.product, required this.quantity});

  final Product product;
  final int quantity;
}

class CartSnapshot {
  const CartSnapshot({required this.id, required this.lines, required this.subtotal});

  final String? id;
  final List<CartLine> lines;
  final double subtotal;

  factory CartSnapshot.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List ? rawItems.whereType<Map<String, dynamic>>() : const <Map<String, dynamic>>[];
    return CartSnapshot(
      id: json['id']?.toString(),
      lines: items.map((item) {
        final images = item['images'];
        return CartLine(
          product: Product(
            id: item['product_id']?.toString() ?? '',
            categoryId: item['category_id']?.toString() ?? '',
            nameAr: item['name_ar']?.toString() ?? '',
            descriptionAr: item['description_ar']?.toString() ?? '',
            price: double.tryParse(item['price']?.toString() ?? '') ?? 0,
            stock: int.tryParse(item['stock']?.toString() ?? '') ?? 0,
            images: images is List ? images.map((image) => image.toString()).toList(growable: false) : const [],
            isFeatured: item['is_featured'] == true,
          ),
          quantity: int.tryParse(item['quantity']?.toString() ?? '') ?? 0,
        );
      }).toList(growable: false),
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0,
    );
  }
}
