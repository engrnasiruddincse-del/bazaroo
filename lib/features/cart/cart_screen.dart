import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/category_visuals.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/quantity_stepper.dart';
import '../../core/widgets/states.dart';
import '../products/products_controller.dart';
import '../products/widgets/product_actions.dart';
import 'cart_controller.dart';

/// App-bar shortcut to the cart, with the number of products in it.
class CartIconButton extends ConsumerWidget {
  const CartIconButton({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(cartCountProvider);
    return IconButton(
      tooltip: 'কার্ট',
      onPressed: () => context.push('/cart'),
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: AppColors.secondary,
        label: Text(Bn.digits(count)),
        child: Icon(Icons.shopping_cart_outlined, color: color),
      ),
    );
  }
}

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(cartBySellerProvider).values.toList();
    final loading = ref.watch(productsControllerProvider).isLoading;
    return Scaffold(
      appBar: AppBar(title: const Text('কার্ট')),
      body: groups.isEmpty
          ? loading
                ? const LoadingView()
                : EmptyState(
                    emoji: '🛒',
                    title: 'কার্ট খালি',
                    message: 'পণ্যের পাতায় "কার্টে" চাপলে পণ্য এখানে জমা হবে।',
                    actions: [
                      FilledButton(
                        onPressed: () => context.go('/home'),
                        child: const Text('পণ্য দেখুন'),
                      ),
                    ],
                  )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (groups.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'প্রতি বিক্রেতার পণ্য আলাদা অর্ডারে যাবে, ডেলিভারি চার্জও আলাদা।',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                for (final lines in groups) ...[
                  _SellerGroup(lines: lines),
                  const SizedBox(height: 12),
                ],
              ],
            ),
    );
  }
}

class _SellerGroup extends ConsumerWidget {
  const _SellerGroup({required this.lines});
  final List<CartLine> lines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final cart = ref.read(cartControllerProvider.notifier);
    final total = lines.fold(0.0, (s, l) => s + l.product.price * l.quantity);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.storefront_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  lines.first.product.sellerName,
                  style: t.titleMedium,
                ),
              ),
            ],
          ),
          for (final (product: p, quantity: q) in lines) ...[
            const Divider(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => context.push('/product/${p.id}'),
                  child: AppImage(
                    p.primaryImage,
                    width: 64,
                    height: 64,
                    borderRadius: BorderRadius.circular(Radii.md),
                    fallbackEmoji: emojiFor(p.categoryId),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall,
                      ),
                      Text(
                        '${Bn.currency(p.price)} / ${p.unit}',
                        style: t.titleSmall?.copyWith(
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'কার্ট থেকে সরান',
                  onPressed: () => cart.remove([p.id]),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: QuantityStepper(
                value: q,
                max: p.quantity,
                onChanged: (v) => cart.setQuantity(p, v),
              ),
            ),
          ],
          const Divider(height: 24),
          Row(
            children: [
              Expanded(child: Text('পণ্যের দাম', style: t.titleSmall)),
              Text(Bn.currency(total), style: t.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'অর্ডার করুন',
            icon: Icons.shopping_bag_rounded,
            onPressed: () => showCheckoutSheet(context, ref, lines),
          ),
        ],
      ),
    );
  }
}
