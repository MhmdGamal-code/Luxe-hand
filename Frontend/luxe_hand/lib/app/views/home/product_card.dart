import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/cart_controller.dart';
import '../../data/models/product.dart';
import '../../theme/app_theme.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartController>();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1.08,
            child: product.imageUrl == null
                ? const ColoredBox(color: LuxColors.charcoal, child: Center(child: Icon(Icons.spa_outlined, size: 32, color: LuxColors.gold)))
                : LayoutBuilder(
                    builder: (context, constraints) => Image.network(
                      product.imageUrl!,
                      semanticLabel: product.nameAr,
                      fit: BoxFit.cover,
                      cacheWidth: constraints.hasBoundedWidth ? (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context)).round() : null,
                      errorBuilder: (context, error, stackTrace) => const ColoredBox(color: LuxColors.charcoal, child: Center(child: Icon(Icons.spa_outlined, size: 32, color: LuxColors.gold))),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.nameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                Text('${product.price.toStringAsFixed(0)} ر.ي', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.gold, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 40,
                  child: OutlinedButton.icon(
                    onPressed: product.stock > 0 ? () => cart.add(product) : null,
                    icon: const Icon(Icons.add_shopping_cart_outlined, size: 17),
                    label: Text(product.stock > 0 ? 'أضف للسلة' : 'غير متوفر', style: const TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
