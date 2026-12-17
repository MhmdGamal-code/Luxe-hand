import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/cart_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/empty_state.dart';

class CartView extends StatelessWidget {
  const CartView({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();
    return Scaffold(
      appBar: AppBar(title: const Text('سلة المشتريات')),
      body: Obx(() {
        if (cart.lines.isEmpty) {
          return const Center(child: EmptyState(title: 'سلتك فارغة', message: 'أضف قطعة يدوية من المتجر لتظهر هنا.', icon: Icons.shopping_bag_outlined));
        }
        final lines = cart.lines.values.toList(growable: false);
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
          itemCount: lines.length + 2,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index < lines.length) {
              final line = lines[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 82,
                        height: 82,
                        child: line.product.imageUrl == null
                            ? const ColoredBox(color: LuxColors.charcoal, child: Icon(Icons.spa_outlined, color: LuxColors.gold))
                            : Image.network(line.product.imageUrl!, semanticLabel: line.product.nameAr, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const ColoredBox(color: LuxColors.charcoal, child: Icon(Icons.spa_outlined, color: LuxColors.gold))),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(line.product.nameAr, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text('${line.product.price.toStringAsFixed(0)} ر.ي', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.gold, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Row(children: [
                        _QuantityButton(icon: Icons.remove, label: 'تقليل الكمية', onTap: () => cart.decrement(line.product.id)),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 13), child: Text('${line.quantity}', style: Theme.of(context).textTheme.titleSmall)),
                        _QuantityButton(icon: Icons.add, label: 'زيادة الكمية', onTap: () => cart.increment(line.product.id)),
                        const Spacer(),
                        IconButton(tooltip: 'إزالة من السلة', onPressed: () => cart.remove(line.product.id), icon: const Icon(Icons.delete_outline, color: LuxColors.stone)),
                      ]),
                    ])),
                  ]),
                ),
              );
            }
            if (index == lines.length) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('المجموع الفرعي'), Text('${cart.subtotal.toStringAsFixed(0)} ر.ي', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: LuxColors.gold, fontWeight: FontWeight.w800))]),
                    const SizedBox(height: 8),
                    Align(alignment: Alignment.centerRight, child: Text('تُحدّد رسوم التوصيل عند تفعيل إتمام الطلب.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone))),
                  ]),
                ),
              );
            }
            return Column(children: [
              ElevatedButton(onPressed: () => Get.toNamed('/checkout'), child: const Text('متابعة إلى إتمام الطلب')),
              const SizedBox(height: 12),
              Text('السلة مؤقتة على هذا الجهاز حتى تفعيل واجهات السلة والطلبات في الخادم.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone, height: 1.5)),
            ]);
          },
        );
      }),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 31,
        height: 31,
        child: IconButton.filledTonal(
          tooltip: label,
          onPressed: onTap,
          padding: EdgeInsets.zero,
          iconSize: 17,
          icon: Icon(icon),
          style: IconButton.styleFrom(backgroundColor: LuxColors.gold.withValues(alpha: .16), foregroundColor: LuxColors.gold),
        ),
      );
}
