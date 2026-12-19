import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/reveal.dart';
import '../widgets/screen_entrance.dart';

class CheckoutView extends StatefulWidget {
  const CheckoutView({super.key});

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _governorate = TextEditingController();
  final _district = TextEditingController();
  final _street = TextEditingController();
  final _notes = TextEditingController();
  String _paymentMethod = 'cash_on_delivery';

  @override
  void initState() {
    super.initState();
    final user = Get.find<AuthController>().user.value;
    _fullName.text = user?.name ?? '';
    _phone.text = user?.phone ?? '';
  }

  @override
  void dispose() {
    _fullName.dispose();
    _phone.dispose();
    _governorate.dispose();
    _district.dispose();
    _street.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _placeOrder(CartController cart) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final order = await cart.createOrder(
      address: {
        'fullName': _fullName.text.trim(),
        'phone': _phone.text.trim(),
        'governorate': _governorate.text.trim(),
        'district': _district.text.trim(),
        'street': _street.text.trim(),
        'notes': _notes.text.trim(),
      },
      paymentMethod: _paymentMethod,
    );
    if (order == null || !mounted) return;
    final orderId = order['id']?.toString() ?? '';
    Get.offAllNamed('/home');
    Get.snackbar('تم استلام طلبك', orderId.isEmpty ? 'سيتم التواصل معك لتأكيد الطلب.' : 'رقم الطلب: $orderId', duration: const Duration(seconds: 6));
  }

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();
    final auth = Get.find<AuthController>();
    return Scaffold(
      appBar: AppBar(title: const Text('إتمام الطلب')),
      body: ScreenEntrance(
        builder: (context, entrance) => Obx(() {
          if (!auth.isSignedIn) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('سجّل الدخول لإرسال الطلب وحفظه في حسابك.', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: () => Get.toNamed('/login'), child: const Text('تسجيل الدخول')),
                ]),
              ),
            );
          }
          if (cart.lines.isEmpty) return const Center(child: Text('سلتك فارغة.'));
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
              children: [
                Reveal(
                  animation: entrance.at(0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('عنوان التوصيل', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 14),
                    _field(_fullName, 'الاسم الكامل', validator: (value) => value == null || value.trim().length < 2 ? 'أدخل الاسم الكامل.' : null),
                    const SizedBox(height: 12),
                    _field(_phone, 'رقم الهاتف', keyboardType: TextInputType.phone, validator: (value) => value == null || !RegExp(r'^7\d{8}$').hasMatch(value.trim()) ? 'أدخل رقم هاتف يمني من 9 أرقام يبدأ بـ 7.' : null),
                    const SizedBox(height: 12),
                    _field(_governorate, 'المحافظة', validator: _required),
                    const SizedBox(height: 12),
                    _field(_district, 'المديرية / الحي', validator: _required),
                    const SizedBox(height: 12),
                    _field(_street, 'الشارع والعنوان بالتفصيل', maxLines: 2, validator: (value) => value == null || value.trim().length < 5 ? 'أدخل عنواناً واضحاً للتوصيل.' : null),
                    const SizedBox(height: 12),
                    _field(_notes, 'ملاحظات إضافية (اختياري)', maxLines: 2),
                  ]),
                ),
                const SizedBox(height: 22),
                Reveal(
                  animation: entrance.at(.1),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('طريقة الدفع', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    _PaymentOption(title: 'الدفع عند الاستلام', subtitle: 'نقداً عند وصول طلبك', value: 'cash_on_delivery', selected: _paymentMethod, onChanged: (value) => setState(() => _paymentMethod = value)),
                    const SizedBox(height: 10),
                    _PaymentOption(title: 'محفظة جيب', subtitle: 'يظل الدفع قيد التأكيد من المتجر', value: 'jawali_wallet', selected: _paymentMethod, onChanged: (value) => setState(() => _paymentMethod = value)),
                    const SizedBox(height: 10),
                    _PaymentOption(title: 'الكريمي', subtitle: 'يظل الدفع قيد التأكيد من المتجر', value: 'al_kuraimi', selected: _paymentMethod, onChanged: (value) => setState(() => _paymentMethod = value)),
                  ]),
                ),
                const SizedBox(height: 22),
                Reveal(
                  animation: entrance.at(.2),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Card(child: Padding(padding: const EdgeInsets.all(17), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('إجمالي السلة'), Text('${cart.subtotal.toStringAsFixed(0)} ر.ي', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: LuxColors.gold, fontWeight: FontWeight.w800))]))),
                    const SizedBox(height: 12),
                    Text('يُحسب الإجمالي ويُخصم المخزون على الخادم. لا يتم تحصيل مدفوعات المحافظ تلقائياً حالياً.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone, height: 1.5)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: cart.isMutating.value ? null : () => _placeOrder(cart),
                      child: cart.isMutating.value ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('تأكيد وإرسال الطلب'),
                    ),
                  ]),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'هذا الحقل مطلوب.' : null;

  Widget _field(TextEditingController controller, String label, {String? Function(String?)? validator, TextInputType? keyboardType, int maxLines = 1}) => TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        minLines: maxLines == 1 ? null : maxLines,
        maxLines: maxLines,
        maxLength: label.contains('ملاحظات') ? 500 : null,
        decoration: InputDecoration(labelText: label, alignLabelWithHint: maxLines > 1),
        validator: validator,
      );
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
