import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/reveal.dart';
import '../widgets/screen_entrance.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    final auth = Get.find<AuthController>();
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي والإعدادات')),
      body: ScreenEntrance(
        builder: (context, entrance) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            Reveal(
              animation: entrance.at(0),
              child: Obx(() {
                final user = auth.user.value;
                if (user == null) {
                  return Card(child: ListTile(leading: const CircleAvatar(backgroundColor: LuxColors.gold, foregroundColor: LuxColors.ink, child: Icon(Icons.person_outline)), title: const Text('تصفّح كضيف'), subtitle: const Text('سجّل الدخول لمتابعة طلباتك'), trailing: const Icon(Icons.arrow_back_ios_new, size: 15), onTap: () => Get.toNamed('/login')));
                }
                return Card(child: ListTile(leading: const CircleAvatar(backgroundColor: LuxColors.gold, foregroundColor: LuxColors.ink, child: Icon(Icons.person_outline)), title: Text(user.name), subtitle: Text(user.email, textDirection: TextDirection.ltr), isThreeLine: true));
              }),
            ),
            const SizedBox(height: 22),
            Reveal(
              animation: entrance.at(.08),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('المظهر', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Card(child: Obx(() => SwitchListTile(
                      value: settings.isDark.value,
                      onChanged: settings.toggleTheme,
                      activeThumbColor: LuxColors.gold,
                      secondary: Icon(settings.isDark.value ? Icons.dark_mode_outlined : Icons.light_mode_outlined, color: LuxColors.gold),
                      title: const Text('الوضع الداكن'),
                      subtitle: Text(settings.isDark.value ? 'مفعّل' : 'غير مفعّل'),
                    ))),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Obx(() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Row(children: [const Icon(Icons.text_fields, color: LuxColors.gold), const SizedBox(width: 12), const Expanded(child: Text('حجم الخط')), Text('${(settings.fontScale.value * 100).round()}%')]),
                          Slider(
                            value: settings.fontScale.value,
                            min: .9,
                            max: 1.2,
                            divisions: 6,
                            activeColor: LuxColors.gold,
                            onChanged: (value) => settings.changeFontScale(value - settings.fontScale.value),
                          ),
                        ])),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 22),
            Reveal(
              animation: entrance.at(.16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('المعلومات', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Card(child: Column(children: [
                  _InfoTile(icon: Icons.info_outline, title: 'حول التطبيق', onTap: () => _showInfo(context, 'حول Lux Hand', 'Lux Hand متجر يمني للحِرف والمنتجات اليدوية.\n\nالإصدار 1.0.0\nDeveloped by All done.')),
                  const Divider(height: 1, indent: 55),
                  _InfoTile(icon: Icons.privacy_tip_outlined, title: 'سياسة الخصوصية', onTap: () => _showInfo(context, 'سياسة الخصوصية', 'ستُنشر سياسة الخصوصية المعتمدة قبل إطلاق خدمات الحساب والطلبات.')),
                  const Divider(height: 1, indent: 55),
                  _InfoTile(icon: Icons.copyright_outlined, title: 'حقوق النشر', onTap: () => _showInfo(context, 'حقوق النشر', '© Lux Hand. جميع الحقوق محفوظة.')),
                ])),
              ]),
            ),
            Obx(() {
              if (!auth.isSignedIn) return const SizedBox.shrink();
              return Reveal(
                animation: entrance.at(.24),
                child: Padding(
                  padding: const EdgeInsets.only(top: 22),
                  child: OutlinedButton.icon(
                    onPressed: auth.isLoading.value ? null : auth.signOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('تسجيل الخروج'),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showInfo(BuildContext context, String title, String content) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content, style: const TextStyle(height: 1.6)),
        actions: [TextButton(onPressed: Get.back, child: const Text('إغلاق'))],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(leading: Icon(icon, color: LuxColors.gold), title: Text(title), trailing: const Icon(Icons.arrow_back_ios_new, size: 15), onTap: onTap);
}
