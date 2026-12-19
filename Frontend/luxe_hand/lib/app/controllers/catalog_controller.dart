import 'package:get/get.dart';

import '../data/models/category.dart';
import '../data/models/product.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/services/api_client.dart';

class CatalogController extends GetxController {
  CatalogController(this._repository);

  final CatalogRepository _repository;
  final RxList<ProductCategory> categories = <ProductCategory>[].obs;
  final RxList<Product> products = <Product>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = false.obs;
  final RxString errorCode = ''.obs;
  int _page = 1;
  final RxString selectedCategoryId = ''.obs;
  final RxString searchQuery = ''.obs;

  List<Product> get visibleProducts {
    final query = searchQuery.value.trim();
    if (query.isEmpty) return products;
    return products.where((product) => product.nameAr.contains(query)).toList(growable: false);
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load({String? categoryId}) async {
    isLoading.value = true;
    errorCode.value = '';
    selectedCategoryId.value = categoryId ?? '';
    _page = 1;
    hasMore.value = false;
    try {
      final results = await Future.wait<Object>([
        _repository.getCategories(),
        _repository.getProducts(categoryId: categoryId),
      ]);
      categories.assignAll(results[0] as List<ProductCategory>);
      final page = results[1] as ProductPage;
      products.assignAll(page.products);
      hasMore.value = page.hasMore;
    } on ApiException catch (error) {
      errorCode.value = error.code;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadNextPage() async {
    if (!hasMore.value || isLoadingMore.value) return;
    isLoadingMore.value = true;
    try {
      final nextPage = await _repository.getProducts(categoryId: selectedCategoryId.value.isEmpty ? null : selectedCategoryId.value, page: _page + 1);
      _page += 1;
      products.addAll(nextPage.products);
      hasMore.value = nextPage.hasMore;
    } on ApiException catch (error) {
      errorCode.value = error.code;
      Get.snackbar('تعذر تحميل المزيد', 'حاول مرة أخرى بعد قليل.');
    } finally {
      isLoadingMore.value = false;
    }
  }

  Future<void> selectCategory(String? id) => load(categoryId: id);
}
