import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/states.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../orders/orders_controller.dart';
import '../orders/widgets/order_card.dart';
import '../products/products_controller.dart';
import 'widgets/my_product_tile.dart';

class SellerDashboardScreen extends ConsumerWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsControllerProvider);
    final mine = ref.watch(myProductsProvider);
    final salesAsync = ref.watch(salesProvider);
    final sales = salesAsync.asData?.value ?? const <Order>[];
    final completed = sales.where((o) => o.status == OrderStatus.delivered).toList();
    final revenue = completed.fold<double>(0, (s, o) => s + o.subtotal);
    final pending = sales.where((o) => o.status == OrderStatus.pending).length;
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('বিক্রেতা ড্যাশবোর্ড')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/add-product'),
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('পণ্য যোগ করুন'),
      ),
      body: productsAsync.isLoading && !productsAsync.hasValue
          ? const LoadingView()
          : RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(ordersControllerProvider);
                await ref.read(productsControllerProvider.notifier).refresh();
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: AppColors.gradientPrimary,
                      borderRadius: BorderRadius.circular(Radii.xl),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('মোট বিক্রির পরিমাণ',
                                style: t.bodyMedium?.copyWith(color: Colors.white70)),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text('ডেমো ডেটা',
                                  style: TextStyle(color: Colors.white, fontSize: 11)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(Bn.currency(revenue),
                            style: t.headlineMedium?.copyWith(color: Colors.white)),
                        Text('${Bn.digits(completed.length)}টি সম্পন্ন অর্ডার থেকে',
                            style: t.bodySmall?.copyWith(color: Colors.white70)),
                        const SizedBox(height: 14),
                        _WeeklyBars(orders: sales),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.7,
                    children: [
                      _StatCard(
                          label: 'মোট পণ্য',
                          value: mine.length,
                          icon: Icons.inventory_2_rounded,
                          color: AppColors.info,
                          onTap: () => context.push('/my-products')),
                      _StatCard(
                          label: 'সক্রিয় পণ্য',
                          value: mine.where((p) => p.status == ProductStatus.active).length,
                          icon: Icons.check_circle_rounded,
                          color: AppColors.success,
                          onTap: () => context.push('/my-products')),
                      _StatCard(
                          label: 'মোট অর্ডার',
                          value: sales.length,
                          icon: Icons.receipt_long_rounded,
                          color: AppColors.secondaryDark,
                          onTap: () => context.push('/orders?tab=sales')),
                      _StatCard(
                          label: 'সম্পন্ন অর্ডার',
                          value: completed.length,
                          icon: Icons.task_alt_rounded,
                          color: const Color(0xFF7C3AED),
                          onTap: () => context.push('/orders?tab=sales')),
                    ],
                  ),
                  if (pending > 0) ...[
                    const SizedBox(height: 12),
                    SurfaceCard(
                      onTap: () => context.push('/orders?tab=sales'),
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_active_rounded,
                              color: AppColors.warning),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                                '${Bn.digits(pending)}টি নতুন অর্ডার আপনার নিশ্চিতকরণের অপেক্ষায়',
                                style: t.titleSmall),
                          ),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                    ),
                  ],
                  SectionHeaderInline(
                    title: 'সাম্প্রতিক অর্ডার',
                    onSeeAll: () => context.push('/orders?tab=sales'),
                  ),
                  if (sales.isEmpty)
                    const EmptyState(
                        compact: true, emoji: '🧾', title: 'এখনো কোনো অর্ডার নেই')
                  else
                    for (final o in sales.take(3)) ...[
                      OrderCard(order: o, asSeller: true),
                      const SizedBox(height: 10),
                    ],
                  SectionHeaderInline(
                    title: 'আমার পণ্য',
                    onSeeAll: () => context.push('/my-products'),
                  ),
                  if (mine.isEmpty)
                    EmptyState(
                      compact: true,
                      emoji: '📦',
                      title: 'এখনো কোনো পণ্য নেই',
                      actions: [
                        FilledButton(
                          onPressed: () => context.push('/add-product'),
                          child: const Text('প্রথম পণ্য যোগ করুন'),
                        ),
                      ],
                    )
                  else
                    for (final p in mine.take(5)) ...[
                      MyProductTile(product: p),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
    );
  }
}

class SectionHeaderInline extends StatelessWidget {
  const SectionHeaderInline({super.key, required this.title, this.onSeeAll});
  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Row(
        children: [
          Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          if (onSeeAll != null)
            TextButton(onPressed: onSeeAll, child: const Text('সব দেখুন')),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  child: Text(Bn.digits(value),
                      style: t.headlineSmall?.copyWith(height: 1.1)),
                ),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Simple 7-day order value bars (no chart library needed).
class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars({required this.orders});
  final List<Order> orders;

  static const _days = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি', 'রবি'];

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = List.generate(7, (i) {
      final d = DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: 6 - i));
      final total = orders
          .where((o) =>
              o.status != OrderStatus.cancelled &&
              o.createdAt.year == d.year &&
              o.createdAt.month == d.month &&
              o.createdAt.day == d.day)
          .fold<double>(0, (s, o) => s + o.subtotal);
      return (d, total);
    });
    final max = days.map((e) => e.$2).fold<double>(0, (a, b) => a > b ? a : b);
    return Semantics(
      label: 'গত ৭ দিনের অর্ডারের মূল্য',
      child: SizedBox(
        height: 96,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (d, v) in days)
              Expanded(
                child: Tooltip(
                  message: Bn.currency(v),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        height: max == 0 ? 4 : 4 + (v / max) * 60,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: v > 0
                              ? const Color(0xFFFFD166)
                              : Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(_days[d.weekday - 1],
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
