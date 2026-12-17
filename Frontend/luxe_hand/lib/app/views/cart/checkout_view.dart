import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/cart_controller.dart';
import '../../theme/app_theme.dart';

class CheckoutView extends StatefulWidget {
  const CheckoutView({super.key});

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  final _formKey = GlobalKey<FormState>();
  final _address = TextEditingController();
  String _paymentMethod = 'cash_on_delivery';

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();
    return Scaffold(
      appBar: AppBar(title: const Text('إتمام الطلب')),
      body: Obx(() {
        if (cart.lines.isEmpty) return const Center(child: Text('سلتك فارغة.'));
        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
            children: [
              Text('عنوان التوصيل', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              TextFormField(
                controller: _address,
                minLines: 2,
                maxLines: 4,
                maxLength: 300,
                decoration: const InputDecoration(labelText: 'المدينة والحي والعنوان بالتفصيل', alignLabelWithHint: true, prefixIcon: Icon(Icons.location_on_outlined)),
                validator: (value) => value == null || value.trim().length < 8 ? 'أدخل عنواناً واضحاً للتوصيل.' : null,
              ),
              const SizedBox(height: 22),
              Text('طريقة الدفع', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _PaymentOption(title: 'الدفع عند الاستلام', subtitle: 'نقداً عند وصول طلبك', value: 'cash_on_delivery', selected: _paymentMethod, onChanged: (value) => setState(() => _paymentMethod = value)),
              const SizedBox(height: 10),
              _PaymentOption(title: 'محفظة جيب', subtitle: 'الدفع عبر Jawali Wallet', value: 'jawali', selected: _paymentMethod, onChanged: (value) => setState(() => _paymentMethod = value)),
              const SizedBox(height: 10),
              _PaymentOption(title: 'الكريمي', subtitle: 'الدفع عبر Al-Kuraimi', value: 'alkuraimi', selected: _paymentMethod, onChanged: (value) => setState(() => _paymentMethod = value)),
              const SizedBox(height: 22),
              Card(child: Padding(padding: const EdgeInsets.all(17), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('إجمالي السلة'), Text('${cart.subtotal.toStringAsFixed(0)} ر.ي', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: LuxColors.gold, fontWeight: FontWeight.w800))]))),
              const SizedBox(height: 15),
              Text('إرسال الطلب والدفع غير مفعّلين بعد؛ ستكتمل هذه الخطوة عند إضافة واجهات الطلبات والدفع إلى الخادم.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone, height: 1.5)),
              const SizedBox(height: 13),
              ElevatedButton(onPressed: null, child: const Text('إرسال الطلب — غير متاح حالياً')),
            ],
          ),
        );
      }),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({required this.title, required this.subtitle, required this.value, required this.selected, required this.onChanged});

  final String title;
  final String subtitle;
  final String value;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Card(
        child: RadioListTile<String>(
          value: value,
          groupValue: selected,
          onChanged: (next) { if (next != null) onChanged(next); },
          activeColor: LuxColors.gold,
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone)),
        ),
      );
}
