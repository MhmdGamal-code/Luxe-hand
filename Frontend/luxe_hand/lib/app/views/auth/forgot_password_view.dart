import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/reveal.dart';
import '../widgets/screen_entrance.dart';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _auth = Get.find<AuthController>();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(leading: IconButton(tooltip: 'رجوع', onPressed: Get.back, icon: const Icon(Icons.arrow_forward))),
        body: ScreenEntrance(
          builder: (context, entrance) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Reveal(
                      animation: entrance.at(0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Icon(Icons.lock_outline, size: 46, color: LuxColors.gold),
                        const SizedBox(height: 24),
                        Text('استعادة كلمة المرور', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        Text('أدخل بريدك الإلكتروني لنرسل رمزاً لإعادة التعيين.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.stone, height: 1.5)),
                      ]),
                    ),
                    const SizedBox(height: 22),
                    Reveal(
                      animation: entrance.at(.1),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.mail_outline)),
                          validator: (value) => value == null || !GetUtils.isEmail(value.trim()) ? 'أدخل بريداً إلكترونياً صحيحاً.' : null,
                        ),
                        const SizedBox(height: 18),
                        Obx(() => ElevatedButton(
                              onPressed: _auth.isLoading.value ? null : _submit,
                              child: _auth.isLoading.value ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('إرسال رمز الاستعادة'),
                            )),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );

  void _submit() {
    if (_formKey.currentState!.validate()) _auth.requestPasswordReset(_email.text);
  }
}
