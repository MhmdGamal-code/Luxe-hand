class Product {
  const Product({
    required this.id,
    required this.categoryId,
    required this.nameAr,
    required this.descriptionAr,
    required this.price,
    required this.stock,
    required this.images,
    required this.isFeatured,
  });

  final String id;
  final String categoryId;
  final String nameAr;
  final String descriptionAr;
  final double price;
  final int stock;
  final List<String> images;
  final bool isFeatured;

  String? get imageUrl => images.isEmpty ? null : images.first;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id']?.toString() ?? '',
        categoryId: json['category_id']?.toString() ?? '',
        nameAr: json['name_ar']?.toString() ?? '',
        descriptionAr: json['description_ar']?.toString() ?? '',
        price: double.tryParse(json['price']?.toString() ?? '') ?? 0,
        stock: int.tryParse(json['stock']?.toString() ?? '') ?? 0,
        images: (json['images'] as List<dynamic>? ?? const []).map((image) => image.toString()).toList(growable: false),
        isFeatured: json['is_featured'] == true,
      );
}
