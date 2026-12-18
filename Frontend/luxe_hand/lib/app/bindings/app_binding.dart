import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/cart_controller.dart';
import '../controllers/catalog_controller.dart';
import '../data/repositories/admin_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/cart_repository.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/services/api_client.dart';
import '../data/services/session_store.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ApiClient(Get.find<SessionStore>()), fenix: true);
    Get.lazyPut(() => AdminRepository(Get.find<ApiClient>()), fenix: true);
    Get.lazyPut(() => AuthRepository(Get.find<ApiClient>(), Get.find<SessionStore>()), fenix: true);
    Get.lazyPut(() => CatalogRepository(Get.find<ApiClient>()), fenix: true);
    Get.lazyPut(() => CartRepository(Get.find<ApiClient>()), fenix: true);
    Get.lazyPut(() => AuthController(Get.find<AuthRepository>()), fenix: true);
    Get.lazyPut(() => CatalogController(Get.find<CatalogRepository>()), fenix: true);
    Get.put(
      CartController(
        Get.find<CartRepository>(),
        isAuthenticated: () => Get.find<AuthController>().isSignedIn,
      ),
      permanent: true,
    );
  }
}
