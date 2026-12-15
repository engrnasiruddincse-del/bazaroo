import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/states.dart';
import '../products/products_controller.dart';
import 'market_prices.dart';

class PricesScreen extends ConsumerWidget {
  const PricesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prices = ref.watch(marketPricesProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('আজকের বাজারদর')),
      body: prices.isEmpty
          ? ref.watch(activeProductsProvider).isLoading
              ? const LoadingView()
              : const EmptyState(emoji: '📊', title: 'এখনো কোনো দাম নেই')
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: [
                Text(Bn.date(DateTime.now()), style: t.titleLarge),
                Text(
                    'Bazaroo-র বিক্রেতা ও দোকানের দাম, সরকারি বাজারদর নয়। কে কত দামে দিচ্ছেন দেখতে চাপ দিন।',
                    style: t.bodyMedium?.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: 12),
                for (final p in prices)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(Radii.lg),
                      clipBehavior: Clip.antiAlias,
                      child: ExpansionTile(
                        shape: const Border(),
                        leading:
                            Text(p.emoji, style: const TextStyle(fontSize: 30)),
                        title: Text(p.name, style: t.titleMedium),
                        subtitle: Text(
                            '${Bn.digits(p.quotes.length)} জন বিক্রেতা',
                            style: t.bodySmall),
                        trailing: Text(
                          '${p.low == p.high ? Bn.currency(p.low) : '${Bn.currency(p.low)}–${Bn.digits(Bn.number(p.high))}'} / ${p.unit}',
                          style: t.titleSmall
                              ?.copyWith(color: AppColors.primaryDark),
                        ),
                        children: [
                          for (final q in p.quotes)
                            ListTile(
                              title: Text(q.item),
                              subtitle: Text(q.seller),
                              trailing: Text(Bn.currency(q.price),
                                  style: t.titleSmall),
                              onTap: () => context.push(q.route),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
