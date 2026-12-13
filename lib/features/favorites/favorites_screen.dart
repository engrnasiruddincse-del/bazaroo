import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/feedback.dart';
import '../../core/widgets/states.dart';
import '../products/products_controller.dart';
import '../products/widgets/product_card.dart';
import 'favorites_controller.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(favoritesControllerProvider);
    final async = ref.watch(productsControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('আমার পছন্দের তালিকা')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorState(
            error: e,
            onRetry: () =>
                ref.read(productsControllerProvider.notifier).refresh()),
        data: (all) {
          final items = all.where((p) => ids.contains(p.id)).toList();
          if (items.isEmpty) {
            return EmptyState(
              emoji: '💚',
              title: 'পছন্দের তালিকা খালি',
              message: 'পণ্যের ❤ চিহ্নে চাপ দিয়ে পছন্দের তালিকায় যোগ করুন।',
              actions: [
                FilledButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('পণ্য দেখুন'),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final p = items[i];
              return Dismissible(
                key: ValueKey(p.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.delete_outline, color: Colors.red),
                ),
                onDismissed: (_) {
                  ref.read(favoritesControllerProvider.notifier).toggle(p.id);
                  showAppSnack(context, 'পছন্দের তালিকা থেকে সরানো হয়েছে');
                },
                child: ProductListTile(product: p),
              );
            },
          );
        },
      ),
    );
  }
}
