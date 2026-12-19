import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/reveal.dart';
import '../widgets/screen_entrance.dart';

class VerifyEmailView extends StatefulWidget {
  const VerifyEmailView({super.key});

  @override
  State<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<VerifyEmailView> {
  final _code = TextEditingController();
  final _auth = Get.find<AuthController>();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(leading: IconButton(tooltip: 'رجوع', onPressed: Get.back, icon: const Icon(Icons.arrow_forward))),
        body: SafeArea(
          child: ScreenEntrance(
            builder: (context, entrance) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Reveal(
                      animation: entrance.at(0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Icon(Icons.email_outlined, size: 48, color: LuxColors.gold),
                        const SizedBox(height: 22),
                        Text('تحقق من بريدك', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 9),
                        Obx(() => Text('أدخل الرمز المكوّن من ٦ أرقام الذي أرسلناه إلى ${_auth.pendingEmail.value}.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.stone, height: 1.6))),
                      ]),
                    ),
                    const SizedBox(height: 26),
                    Reveal(
                      animation: entrance.at(.08),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        TextField(
                          controller: _code,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.ltr,
                          maxLength: 6,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(letterSpacing: 10, fontWeight: FontWeight.w700),
                          decoration: const InputDecoration(counterText: '', hintText: '••••••'),
                        ),
                        const SizedBox(height: 20),
                        Obx(() => ElevatedButton(
                              onPressed: _auth.isLoading.value ? null : () => _auth.verifyEmail(_code.text),
                              child: _auth.isLoading.value ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('تأكيد البريد'),
                            )),
                      ]),
                    ),
                    const SizedBox(height: 10),
                    Reveal(
                      animation: entrance.at(.16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        TextButton(onPressed: _auth.resendVerificationCode, child: const Text('إعادة إرسال الرمز')),
                        TextButton(onPressed: () => Get.toNamed('/login'), child: const Text('العودة إلى تسجيل الدخول')),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
