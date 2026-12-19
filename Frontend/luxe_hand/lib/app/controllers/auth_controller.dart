import 'package:get/get.dart';

import 'cart_controller.dart';
import '../data/models/user.dart';
import '../data/repositories/auth_repository.dart';
import '../data/services/api_client.dart';
import '../data/services/session_store.dart';

class AuthController extends GetxController {
  AuthController(this._repository);

  final AuthRepository _repository;
  final Rxn<AppUser> user = Rxn<AppUser>();
  final RxBool isLoading = false.obs;
  final RxString pendingEmail = ''.obs;

  bool get isSignedIn => user.value != null;

  Future<void> restoreSession() async {
    final accessToken = await Get.find<SessionStore>().readAccessToken();
    if (accessToken == null) {
      Get.find<CartController>().resetLocal();
      return;
    }
    try {
      user.value = await _repository.currentUser();
      await Get.find<CartController>().load();
    } on ApiException {
      user.value = null;
      Get.find<CartController>().resetLocal();
    }
  }

  Future<bool> signIn(String email, String password) async {
    isLoading.value = true;
    try {
      user.value = await _repository.login(email: email, password: password);
      await Get.find<CartController>().load();
      Get.offAllNamed('/home');
      return true;
    } on ApiException catch (error) {
      Get.snackbar('تعذر تسجيل الدخول', _messageFor(error));
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> register({required String name, required String email, required String phone, required String password}) async {
    isLoading.value = true;
    try {
      await _repository.register(name: name, email: email, phone: phone, password: password);
      pendingEmail.value = email.trim().toLowerCase();
      Get.toNamed('/verify-email');
      return true;
    } on ApiException catch (error) {
      Get.snackbar('تعذر إنشاء الحساب', _messageFor(error));
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resendVerificationCode() async {
    if (pendingEmail.value.isEmpty) return;
    isLoading.value = true;
    try {
      await _repository.resendCode(email: pendingEmail.value);
      Get.snackbar('تم الإرسال', 'إذا كان البريد مسجلاً، فسيصلك رمز جديد قريباً.');
    } on ApiException catch (error) {
      Get.snackbar('تعذر إرسال الرمز', _messageFor(error));
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> requestPasswordReset(String email) async {
    isLoading.value = true;
    try {
      await _repository.requestPasswordReset(email);
      pendingEmail.value = email.trim().toLowerCase();
      Get.toNamed('/reset-password');
      return true;
    } on ApiException catch (error) {
      Get.snackbar('تعذر إرسال الرمز', _messageFor(error));
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> resetPassword({required String code, required String newPassword}) async {
    isLoading.value = true;
    try {
      await _repository.resetPassword(email: pendingEmail.value, code: code, newPassword: newPassword);
      Get.offAllNamed('/login');
      Get.snackbar('تم تحديث كلمة المرور', 'يمكنك تسجيل الدخول بكلمة المرور الجديدة.');
      return true;
    } on ApiException catch (error) {
      Get.snackbar('تعذر تحديث كلمة المرور', _messageFor(error));
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> verifyEmail(String code) async {
    isLoading.value = true;
    try {
      await _repository.verifyEmail(email: pendingEmail.value, code: code);
      Get.offAllNamed('/login');
      return true;
    } on ApiException catch (error) {
      Get.snackbar('تعذر التحقق', _messageFor(error));
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signOut() async {
    isLoading.value = true;
    try {
      await _repository.logout();
    } on ApiException {
      await Get.find<SessionStore>().clear();
    } finally {
      user.value = null;
      Get.find<CartController>().resetLocal();
      isLoading.value = false;
      Get.offAllNamed('/home');
    }
  }

  String _messageFor(ApiException error) {
    return switch (error.code) {
      'NETWORK_ERROR' => 'تحقق من اتصال الإنترنت ثم حاول مجدداً.',
      'EMAIL_NOT_VERIFIED' => 'تحقق من بريدك الإلكتروني قبل تسجيل الدخول.',
      'ACCOUNT_LOCKED' => 'تم إيقاف المحاولات مؤقتاً. حاول بعد قليل.',
      'INVALID_CREDENTIALS' => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
      'AUTH_NOT_CONFIGURED' => 'خدمة الدخول غير جاهزة حالياً.',
      'EMAIL_NOT_CONFIGURED' => 'خدمة البريد الإلكتروني غير متاحة حالياً.',
      'DATABASE_NOT_CONFIGURED' => 'خدمة الحسابات غير جاهزة حالياً.',
      'API_NOT_CONFIGURED' => 'إعداد الاتصال الآمن بالخادم غير مكتمل.',
      'INVALID_CODE' => 'الرمز غير صحيح أو انتهت صلاحيته.',
      _ => 'لم نتمكن من إتمام الطلب. حاول مرة أخرى لاحقاً.',
    };
  }
}
