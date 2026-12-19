import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/reveal.dart';
import '../widgets/screen_entrance.dart';

class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({super.key});

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _auth = Get.find<AuthController>();

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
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
                        Text('اختر كلمة مرور جديدة', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        Obx(() => Text('أدخل رمز التحقق المرسل إلى ${_auth.pendingEmail.value}.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.stone, height: 1.5))),
                      ]),
                    ),
                    const SizedBox(height: 22),
                    Reveal(
                      animation: entrance.at(.08),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        TextFormField(
                          controller: _code,
                          keyboardType: TextInputType.number,
                          textDirection: TextDirection.ltr,
                          maxLength: 6,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                          decoration: const InputDecoration(labelText: 'رمز التحقق', counterText: '', prefixIcon: Icon(Icons.lock_outline)),
                          validator: (value) => value == null || !RegExp(r'^\d{6}$').hasMatch(value) ? 'أدخل الرمز المكوّن من ٦ أرقام.' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _password,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة', helperText: '١٢ حرفاً على الأقل، مع حرف كبير ورقم ورمز', prefixIcon: Icon(Icons.lock_outline)),
                          validator: _validatePassword,
                        ),
                      ]),
                    ),
                    const SizedBox(height: 20),
                    Reveal(
                      animation: entrance.at(.16),
                      child: Obx(() => ElevatedButton(
                            onPressed: _auth.isLoading.value ? null : _submit,
                            child: _auth.isLoading.value ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('تحديث كلمة المرور'),
                          )),
                    ),
                  ]),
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
    if (_formKey.currentState!.validate()) _auth.resetPassword(code: _code.text, newPassword: _password.text);
  }
}
