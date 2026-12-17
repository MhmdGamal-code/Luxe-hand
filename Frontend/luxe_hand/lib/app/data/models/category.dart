class ProductCategory {
  const ProductCategory({required this.id, required this.nameAr, this.nameEn, this.image});

  final String id;
  final String nameAr;
  final String? nameEn;
  final String? image;

  factory ProductCategory.fromJson(Map<String, dynamic> json) => ProductCategory(
        id: json['id']?.toString() ?? '',
        nameAr: json['name_ar']?.toString() ?? '',
        nameEn: json['name_en']?.toString(),
        image: json['image']?.toString(),
      );
}
