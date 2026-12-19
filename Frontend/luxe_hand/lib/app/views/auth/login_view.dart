import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/reveal.dart';
import '../widgets/screen_entrance.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = Get.find<AuthController>();

  @override
  void dispose() {
    _email.dispose();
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
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
                  child: Form(
                    key: _formKey,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Reveal(
                        animation: entrance.at(0),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          const _BrandMark(),
                          const SizedBox(height: 28),
                          Text('مرحباً بعودتك', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 8),
                          Text('سجّل دخولك لمتابعة اختياراتك.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.stone)),
                        ]),
                      ),
                      const SizedBox(height: 28),
                      Reveal(
                        animation: entrance.at(.08),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            textDirection: TextDirection.ltr,
                            decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.mail_outline)),
                            validator: (value) => value == null || !GetUtils.isEmail(value.trim()) ? 'أدخل بريداً إلكترونياً صحيحاً.' : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _password,
                            obscureText: true,
                            decoration: const InputDecoration(labelText: 'كلمة المرور', prefixIcon: Icon(Icons.lock_outline)),
                            validator: (value) => value == null || value.isEmpty ? 'أدخل كلمة المرور.' : null,
                          ),
                        ]),
                      ),
                      const SizedBox(height: 23),
                      Reveal(
                        animation: entrance.at(.16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Obx(() => ElevatedButton(
                                onPressed: _auth.isLoading.value ? null : _submit,
                                child: _auth.isLoading.value ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('تسجيل الدخول'),
                              )),
                          const SizedBox(height: 18),
                          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text('ليس لديك حساب؟', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.stone)),
                            TextButton(onPressed: () => Get.toNamed('/register'), child: const Text('أنشئ حساباً')),
                          ]),
                          TextButton(onPressed: () => Get.toNamed('/forgot-password'), child: const Text('نسيت كلمة المرور؟')),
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

  void _submit() {
    if (_formKey.currentState!.validate()) _auth.signIn(_email.text, _password.text);
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 46, height: 46, decoration: BoxDecoration(border: Border.all(color: LuxColors.gold), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.spa_outlined, color: LuxColors.gold)),
        const SizedBox(width: 12),
        Text('Lux Hand', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 1)),
      ]);
}
