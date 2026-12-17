import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../theme/app_theme.dart';

class AdminView extends StatelessWidget {
  const AdminView({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Get.find<AuthController>().user.value;
    if (user == null || !user.isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) => Get.offAllNamed('/home'));
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('إدارة Lux Hand')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: LuxColors.charcoal, borderRadius: BorderRadius.circular(22)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.store_mall_directory_outlined, color: LuxColors.gold, size: 28),
              const SizedBox(height: 14),
              Text('أهلاً ${user.name}', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: LuxColors.cream, fontWeight: FontWeight.w800)),
              const SizedBox(height: 7),
              Text('مساحة إدارة المتجر', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.stone)),
            ]),
          ),
          const SizedBox(height: 18),
          const _AdminFeature(icon: Icons.inventory_2_outlined, title: 'المنتجات والفئات', detail: 'إضافة المنتجات وتعديلها وتنظيم الفئات'),
          const SizedBox(height: 10),
          const _AdminFeature(icon: Icons.receipt_long_outlined, title: 'الطلبات', detail: 'مراجعة الطلبات وتحديث مراحل التجهيز'),
          const SizedBox(height: 10),
          const _AdminFeature(icon: Icons.people_outline, title: 'العملاء والصلاحيات', detail: 'إدارة حسابات العملاء وأدوارهم'),
          const SizedBox(height: 10),
          const _AdminFeature(icon: Icons.manage_history_outlined, title: 'سجل النشاط', detail: 'مراجعة العمليات الإدارية الأخيرة'),
          const SizedBox(height: 18),
          Text('واجهة الإدارة ستُربط بواجهات إدارة المنتجات والطلبات بعد إضافتها إلى الخادم. صلاحيات الإدارة يجب أن تُتحقق على الخادم لكل عملية.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone, height: 1.6)),
        ],
      ),
    );
  }
}

class _AdminFeature extends StatelessWidget {
  const _AdminFeature({required this.icon, required this.title, required this.detail});

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: LuxColors.gold.withValues(alpha: .13), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: LuxColors.gold)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(detail, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone)),
          trailing: const Icon(Icons.lock_outline, size: 17, color: LuxColors.stone),
        ),
      );
}
