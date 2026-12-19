import '../models/category.dart';
import '../models/product.dart';
import '../services/api_client.dart';

class ProductPage {
  const ProductPage({required this.products, required this.hasMore});

  final List<Product> products;
  final bool hasMore;
}

class CatalogRepository {
  CatalogRepository(this._api);

  final ApiClient _api;

  Future<List<ProductCategory>> getCategories() async {
    final payload = await _api.get('/catalog/categories');
    final data = payload['data'];
    if (data is! List) throw const ApiException('INVALID_RESPONSE', 'Unexpected response from catalog.');
    return data.whereType<Map<String, dynamic>>().map(ProductCategory.fromJson).toList(growable: false);
  }

  Future<ProductPage> getProducts({String? categoryId, int page = 1}) async {
    final query = <String, String>{'page': '$page', 'limit': '30'};
    if (categoryId != null && categoryId.isNotEmpty) query['categoryId'] = categoryId;
    final payload = await _api.get('/catalog/products?${Uri(queryParameters: query).query}');
    final data = payload['data'];
    if (data is! List) throw const ApiException('INVALID_RESPONSE', 'Unexpected response from catalog.');
    final pagination = payload['pagination'];
    return ProductPage(
      products: data.whereType<Map<String, dynamic>>().map(Product.fromJson).toList(growable: false),
      hasMore: pagination is Map<String, dynamic> && pagination['hasMore'] == true,
    );
  }
}
