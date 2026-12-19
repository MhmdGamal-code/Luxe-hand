import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../core/validation/yemeni_phone_validator.dart';
import '../../theme/app_theme.dart';
import '../widgets/reveal.dart';
import '../widgets/screen_entrance.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _auth = Get.find<AuthController>();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(leading: IconButton(tooltip: 'رجوع', onPressed: Get.back, icon: const Icon(Icons.arrow_forward))),
        body: SafeArea(
          child: ScreenEntrance(
            builder: (context, entrance) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 32),
                  child: Form(
                    key: _formKey,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Reveal(
                        animation: entrance.at(0),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text('أنشئ حسابك', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 8),
                          Text('خطوة بسيطة لتصل إليك حِرف Lux Hand.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.stone)),
                        ]),
                      ),
                      const SizedBox(height: 26),
                      Reveal(
                        animation: entrance.at(.08),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          TextFormField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'الاسم الكامل', prefixIcon: Icon(Icons.person_outline)), validator: (value) => value == null || value.trim().length < 2 ? 'أدخل اسمك.' : null),
                          const SizedBox(height: 13),
                          TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.mail_outline)), validator: (value) => value == null || !GetUtils.isEmail(value.trim()) ? 'أدخل بريداً إلكترونياً صحيحاً.' : null),
                          const SizedBox(height: 13),
                          TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            textDirection: TextDirection.ltr,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
                            decoration: const InputDecoration(labelText: 'رقم الهاتف اليمني', helperText: '٩ أرقام دون رمز الدولة', prefixIcon: Icon(Icons.phone_outlined)),
                            validator: (value) => value == null || !YemeniPhoneValidator.isValid(value) ? 'أدخل رقماً يمنياً من ٩ أرقام يبدأ بـ 7.' : null,
                          ),
                          const SizedBox(height: 13),
                          TextFormField(
                            controller: _password,
                            obscureText: true,
                            decoration: const InputDecoration(labelText: 'كلمة المرور', helperText: '١٢ حرفاً على الأقل، مع حرف كبير ورقم ورمز', prefixIcon: Icon(Icons.lock_outline)),
                            validator: _validatePassword,
                          ),
                        ]),
                      ),
                      const SizedBox(height: 22),
                      Reveal(
                        animation: entrance.at(.16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Obx(() => ElevatedButton(
                                onPressed: _auth.isLoading.value ? null : _submit,
                                child: _auth.isLoading.value ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('إنشاء الحساب'),
                              )),
                          const SizedBox(height: 14),
                          TextButton(onPressed: () => Get.toNamed('/login'), child: const Text('لديك حساب؟ تسجيل الدخول')),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  String? _validatePassword(String? value) {
    if (value == null || value.length < 12 || value.length > 128) return 'كلمة المرور يجب أن تكون بين ١٢ و١٢٨ حرفاً.';
    if (!RegExp(r'[a-z]').hasMatch(value) || !RegExp(r'[A-Z]').hasMatch(value) || !RegExp(r'\d').hasMatch(value) || !RegExp(r'[^A-Za-z0-9]').hasMatch(value)) {
      return 'أضف حرفاً كبيراً وصغيراً ورقماً ورمزاً.';
    }
    return null;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      _auth.register(name: _name.text, email: _email.text, phone: _phone.text, password: _password.text);
    }
  }
}
