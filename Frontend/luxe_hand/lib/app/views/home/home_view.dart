import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../controllers/catalog_controller.dart';
import '../../core/app_config.dart';
import '../../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/reveal.dart';
import '../widgets/section_heading.dart';
import 'product_card.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with TickerProviderStateMixin {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _productsKey = GlobalKey();
  late final CatalogController _catalog;
  late final AuthController _auth;
  late final AnimationController _entrance;
  late final AnimationController _gridEntrance;
  Timer? _gridTimer;
  bool _gridStarted = false;
  bool _motionChecked = false;

  @override
  void initState() {
    super.initState();
    _catalog = Get.find<CatalogController>();
    _auth = Get.find<AuthController>();
    _auth.restoreSession();
    _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
    _gridEntrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_motionChecked) return;
    _motionChecked = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _entrance.value = 1;
      _gridEntrance.value = 1;
      _gridStarted = true;
    }
  }

  @override
  void dispose() {
    _gridTimer?.cancel();
    _entrance.dispose();
    _gridEntrance.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Animation<double> _section(double start, {double duration = .45}) =>
      _entrance.drive(CurveTween(curve: Interval(start, start + duration, curve: Curves.easeOutCubic)));

  Animation<double> _gridItem(int index) {
    final start = index.clamp(0, 5).toDouble() * .08;
    return _gridEntrance.drive(CurveTween(curve: Interval(start, start + .5, curve: Curves.easeOutCubic)));
  }

  void _startGridEntrance() {
    if (_gridStarted) return;
    _gridStarted = true;
    final total = _entrance.duration!;
    final sectionStart = total * .4;
    final elapsed = total * _entrance.value;
    _gridTimer = Timer(sectionStart > elapsed ? sectionStart - elapsed : Duration.zero, () {
      if (mounted) _gridEntrance.forward();
    });
  }

  Future<void> _openWhatsApp() async {
    final uri = Uri.parse('https://wa.me/${AppConfig.whatsappPhone}?text=${Uri.encodeComponent('مرحباً، لدي استفسار حول منتجات Lux Hand.')}');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      Get.snackbar('تعذر فتح واتساب', 'يرجى المحاولة مرة أخرى لاحقاً.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _catalog.load,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: Reveal(animation: _section(0), child: _header(context))),
              SliverToBoxAdapter(child: Reveal(animation: _section(.06), child: _guestActions(context))),
              SliverToBoxAdapter(
                child: Reveal(animation: _section(.12, duration: .55), offset: 24, scaleFrom: .97, child: _hero(context)),
              ),
              SliverToBoxAdapter(child: Reveal(animation: _section(.24), child: _categorySection(context))),
              SliverToBoxAdapter(key: _productsKey, child: Reveal(animation: _section(.32), child: _productHeading(context))),
              Obx(() => SliverMainAxisGroup(slivers: _productSlivers(context))),
              SliverToBoxAdapter(child: Reveal(animation: _section(.5), child: _footer(context))),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Reveal(
        animation: _section(.45),
        offset: 24,
        child: Obx(() => NavigationBar(
            selectedIndex: 0,
            onDestinationSelected: (index) {
              if (index == 1) Get.toNamed('/cart');
              if (index == 2) Get.toNamed('/settings');
            },
            destinations: [
              const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'المتجر'),
              NavigationDestination(
                icon: Badge(isLabelVisible: cart.itemCount > 0, label: Text('${cart.itemCount}'), child: const Icon(Icons.shopping_bag_outlined)),
                selectedIcon: Badge(isLabelVisible: cart.itemCount > 0, label: Text('${cart.itemCount}'), child: const Icon(Icons.shopping_bag)),
                label: 'السلة',
              ),
              const NavigationDestination(icon: Icon(Icons.tune), label: 'حسابي'),
            ],
          )),
      ),
    );
  }

  Widget _header(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(border: Border.all(color: LuxColors.gold.withValues(alpha: .65)), borderRadius: BorderRadius.circular(15)),
              child: const Icon(Icons.spa_outlined, color: LuxColors.gold, size: 23),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Lux Hand', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: .5)),
                Text('حِرفٌ تُصنع على مهل', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: LuxColors.stone)),
              ]),
            ),
            Obx(() {
              final user = _auth.user.value;
              if (user == null) return const SizedBox(width: 8);
              return IconButton(
                tooltip: user.isAdmin ? 'لوحة الإدارة' : 'الإعدادات',
                onPressed: user.isAdmin ? () => Get.toNamed('/admin') : () => Get.toNamed('/settings'),
                icon: Icon(user.isAdmin ? Icons.admin_panel_settings_outlined : Icons.person_outline),
              );
            }),
          ],
        ),
      );

  Widget _guestActions(BuildContext context) => Obx(() {
        if (_auth.user.value != null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Get.toNamed('/login'), child: const Text('تسجيل الدخول'))),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(onPressed: () => Get.toNamed('/register'), child: const Text('إنشاء حساب'))),
          ]),
        );
      });

  Widget _hero(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 248,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/images/lux-hand-atelier.png', fit: BoxFit.cover, excludeFromSemantics: true),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [LuxColors.ink, LuxColors.ink, Colors.transparent],
                      stops: [0, .47, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  top: 22,
                  bottom: 22,
                  width: MediaQuery.sizeOf(context).width * .48,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('تفاصيل صغيرة،\nأثرٌ يبقى', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, height: 1.3, color: LuxColors.cream)),
                      const SizedBox(height: 9),
                      Text('اكتشف قطعاً يدوية صُنعت لترافق يومك.', style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5, color: LuxColors.cream.withValues(alpha: .82))),
                      const SizedBox(height: 16),
                      SizedBox(height: 42, child: ElevatedButton(onPressed: _scrollToProducts, child: const Text('تصفّح المجموعة'))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _categorySection(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionHeading(title: 'تسوّق حسب الفئة'),
          const SizedBox(height: 13),
          Obx(() {
            if (_catalog.isLoading.value && _catalog.categories.isEmpty) {
              return const SizedBox(height: 44, child: Align(alignment: Alignment.centerRight, child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))));
            }
            if (_catalog.categories.isEmpty) return const SizedBox.shrink();
            return SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _catalog.categories.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final all = index == 0;
                  final category = all ? null : _catalog.categories[index - 1];
                  final selected = all ? _catalog.selectedCategoryId.value.isEmpty : _catalog.selectedCategoryId.value == category!.id;
                  return ChoiceChip(
                    label: Text(all ? 'الكل' : category!.nameAr),
                    selected: selected,
                    onSelected: (_) => _catalog.selectCategory(all ? null : category!.id),
                    selectedColor: LuxColors.gold,
                    labelStyle: TextStyle(color: selected ? LuxColors.ink : Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600),
                    side: BorderSide(color: LuxColors.stone.withValues(alpha: .25)),
                    showCheckmark: false,
                  );
                },
              ),
            );
          }),
        ]),
      );

  Widget _productHeading(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          const Expanded(child: SectionHeading(title: 'اختياراتنا')),
          SizedBox(
            width: 116,
            height: 40,
            child: TextField(
              controller: _searchController,
              onChanged: (value) => _catalog.searchQuery.value = value,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(hintText: 'بحث', prefixIcon: Icon(Icons.search, size: 19), contentPadding: EdgeInsets.symmetric(vertical: 8)),
            ),
          ),
        ]),
      );

  List<Widget> _productSlivers(BuildContext context) {
    if (_catalog.isLoading.value && _catalog.products.isEmpty) {
      return const [
        SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(36), child: Center(child: CircularProgressIndicator()))),
      ];
    }
    if (_catalog.errorCode.value.isNotEmpty && _catalog.products.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Reveal(
            animation: _section(.4),
            child: Column(children: [
              const EmptyState(title: 'تعذر تحميل المنتجات', message: 'تحقق من اتصالك ثم حاول مرة أخرى.', icon: Icons.wifi_off_outlined),
              TextButton.icon(onPressed: _catalog.load, icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
            ]),
          ),
        ),
      ];
    }
    final products = _catalog.visibleProducts;
    if (products.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Reveal(
            animation: _section(.4),
            child: const EmptyState(title: 'لا توجد منتجات معروضة الآن', message: 'ستظهر هنا القطع المتاحة فور نشرها في المتجر.'),
          ),
        ),
      ];
    }
    _startGridEntrance();
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 700 ? 3 : 2;
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: columns == 3 ? .7 : width < 360 ? .56 : .63,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => Reveal(
              animation: _gridItem(index),
              offset: 14,
              child: ProductCard(product: products[index]),
            ),
            childCount: products.length,
          ),
        ),
      ),
      if (_catalog.hasMore.value)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: _catalog.isLoadingMore.value
                ? const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                : OutlinedButton(onPressed: _catalog.loadNextPage, child: const Text('عرض المزيد')),
          ),
        ),
    ];
  }

  void _scrollToProducts() {
    final target = _productsKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 350), alignment: .08);
      return;
    }
    _scrollController.animateTo(390, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  Widget _footer(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 8),
        child: Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: const CircleAvatar(backgroundColor: LuxColors.gold, foregroundColor: LuxColors.ink, child: Icon(Icons.chat_bubble_outline)),
            title: const Text('نحن هنا لمساعدتك'),
            subtitle: const Text('تواصل معنا مباشرة عبر واتساب'),
            trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
            onTap: _openWhatsApp,
          ),
        ),
      );
}
