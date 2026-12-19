import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/services/api_client.dart';
import '../../theme/app_theme.dart';
import '../widgets/reveal.dart';
import '../widgets/screen_entrance.dart';

class AdminView extends StatefulWidget {
  const AdminView({super.key});

  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> {
  late final AdminRepository _repository;
  late Future<Map<String, dynamic>> _dashboard;
  late Future<List<Map<String, dynamic>>> _orders;
  final Set<String> _updatingOrderIds = {};

  @override
  void initState() {
    super.initState();
    _repository = Get.find<AdminRepository>();
    _reload();
  }

  void _reload() {
    _dashboard = _repository.getDashboard();
    _orders = _repository.getOrders();
  }

  Future<void> _refresh() async {
    setState(_reload);
    try {
      await Future.wait<Object>([_dashboard, _orders]);
    } on Object {
      return;
    }
  }

  Future<void> _updateStatus(String id, String status) async {
    setState(() => _updatingOrderIds.add(id));
    try {
      await _repository.updateOrderStatus(id, status);
      if (!mounted) return;
      Get.snackbar('تم تحديث الطلب', 'الحالة الجديدة: ${_statusLabel(status)}');
      await _refresh();
    } on ApiException catch (error) {
      if (!mounted) return;
      final message = error.code == 'INVALID_ORDER_TRANSITION'
          ? 'لا يمكن نقل الطلب إلى هذه الحالة.'
          : 'تعذّر تحديث الطلب. حدّث الصفحة وحاول مرة أخرى.';
      Get.snackbar('تعذر تحديث الطلب', message);
    } finally {
      if (mounted) setState(() => _updatingOrderIds.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Get.find<AuthController>().user.value;
    if (user == null || !user.isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) => Get.offAllNamed('/home'));
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('إدارة Lux Hand'), actions: [IconButton(tooltip: 'تحديث البيانات', onPressed: _refresh, icon: const Icon(Icons.refresh))]),
      body: ScreenEntrance(
        builder: (context, entrance) => RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Reveal(
                animation: entrance.at(0),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: LuxColors.charcoal, borderRadius: BorderRadius.circular(22)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.store, color: LuxColors.gold, size: 28),
                    const SizedBox(height: 14),
                    Text('أهلاً ${user.name}', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: LuxColors.cream, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    Text('بيانات مباشرة من قاعدة المتجر', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.stone)),
                  ]),
                ),
              ),
              const SizedBox(height: 22),
              Reveal(
                animation: entrance.at(.08),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('ملخص المتجر', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  FutureBuilder<Map<String, dynamic>>(
                    future: _dashboard,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                      if (snapshot.hasError || !snapshot.hasData) return _RetryCard(message: 'تعذر تحميل ملخص المتجر.', onRetry: _refresh);
                      final data = snapshot.data!;
                      final products = _count(data['products'], 'total');
                      final categories = _count(data['categories'], 'total');
                      final users = _count(data['users'], 'total');
                      final orderData = data['orders'];
                      return Column(children: [
                        Row(children: [
                          Expanded(child: _MetricCard(title: 'المنتجات النشطة', value: _count(data['products'], 'active'), detail: 'من $products')),
                          const SizedBox(width: 10),
                          Expanded(child: _MetricCard(title: 'الفئات', value: _count(data['categories'], 'active'), detail: 'من $categories')),
                        ]),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(child: _MetricCard(title: 'العملاء', value: users, detail: 'حساب')),
                          const SizedBox(width: 10),
                          Expanded(child: _MetricCard(title: 'طلبات معلّقة', value: _count(orderData, 'pending'), detail: 'من ${_count(orderData, 'total')}')),
                        ]),
                        const SizedBox(height: 10),
                        _MetricCard(title: 'إيراد مدفوع', value: '${data['paidRevenue'] ?? '0'} ر.ي', detail: 'الطلبات المؤكدة فقط'),
                      ]);
                    },
                  ),
                ]),
              ),
              const SizedBox(height: 24),
              Reveal(
                animation: entrance.at(.16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Expanded(child: Text('أحدث الطلبات', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
                    TextButton(onPressed: _refresh, child: const Text('تحديث')),
                  ]),
                  const SizedBox(height: 8),
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: _orders,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                      if (snapshot.hasError || !snapshot.hasData) return _RetryCard(message: 'تعذر تحميل الطلبات.', onRetry: _refresh);
                      if (snapshot.data!.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(20), child: Text('لا توجد طلبات حتى الآن.', textAlign: TextAlign.center)));
                      return Column(children: snapshot.data!.map((order) => _orderCard(context, order)).toList(growable: false));
                    },
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _orderCard(BuildContext context, Map<String, dynamic> order) {
    final id = order['id']?.toString() ?? '';
    final status = order['status']?.toString() ?? 'pending';
    final nextStatuses = _nextStatuses(status);
    final address = order['address'];
    final phone = address is Map<String, dynamic> ? address['phone']?.toString() : null;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(order['customer_name']?.toString() ?? 'عميل', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
            Text('${order['total'] ?? '0'} ر.ي', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: LuxColors.gold, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 5),
          Text([if (phone != null) phone, _statusLabel(status), _paymentLabel(order['payment_method']?.toString() ?? '')].join(' · '), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone)),
          const SizedBox(height: 10),
          if (nextStatuses.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: DropdownButton<String>(
                hint: const Text('تحديث حالة الطلب'),
                underline: const SizedBox.shrink(),
                items: nextStatuses.map((next) => DropdownMenuItem(value: next, child: Text(_statusLabel(next)))).toList(growable: false),
                onChanged: _updatingOrderIds.contains(id) ? null : (next) { if (next != null) _updateStatus(id, next); },
              ),
            )
          else
            Text('الحالة نهائية', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone)),
          if (_updatingOrderIds.contains(id)) const LinearProgressIndicator(minHeight: 2),
        ]),
      ),
    );
  }

  int _count(dynamic data, String key) {
    if (data is! Map<String, dynamic>) return 0;
    final value = data[key];
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  List<String> _nextStatuses(String status) => switch (status) {
        'pending' => ['processing', 'cancelled'],
        'processing' => ['shipped', 'cancelled'],
        'shipped' => ['delivered'],
        _ => const [],
      };

  String _statusLabel(String status) => switch (status) {
        'pending' => 'قيد الانتظار',
        'processing' => 'قيد التجهيز',
        'shipped' => 'تم الشحن',
        'delivered' => 'تم التسليم',
        'cancelled' => 'ملغي',
        _ => status,
      };

  String _paymentLabel(String method) => switch (method) {
        'cash_on_delivery' => 'الدفع عند الاستلام',
        'jawali_wallet' => 'محفظة جيب',
        'al_kuraimi' => 'الكريمي',
        _ => method,
      };
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.title, required this.value, required this.detail});

  final String title;
  final Object value;
  final String detail;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone)),
              const SizedBox(height: 8),
              Text('$value', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            ])),
            Text(detail, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone)),
          ]),
        ),
      );
}

class _RetryCard extends StatelessWidget {
  const _RetryCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [Expanded(child: Text(message)), TextButton(onPressed: onRetry, child: const Text('إعادة المحاولة'))]),
        ),
      );
}
