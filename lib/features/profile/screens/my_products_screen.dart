import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/product.dart';
import '../../products/products_controller.dart';
import '../../seller_dashboard/widgets/my_product_tile.dart';

class MyProductsScreen extends ConsumerStatefulWidget {
  const MyProductsScreen({super.key});

  @override
  ConsumerState<MyProductsScreen> createState() => _MyProductsScreenState();
}

class _MyProductsScreenState extends ConsumerState<MyProductsScreen> {
  ProductStatus? _status;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(productsControllerProvider);
    final mine = ref.watch(myProductsProvider);
    final list =
        _status == null ? mine : mine.where((p) => p.status == _status).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('আমার পণ্য')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'পণ্য যোগ করুন',
        onPressed: () => context.push('/add-product'),
        child: const Icon(Icons.add_rounded),
      ),
      body: async.isLoading && !async.hasValue
          ? const LoadingView()
          : Column(
              children: [
                SizedBox(
                  height: 54,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    children: [
                      for (final (label, s) in [
                        ('সব (${Bn.digits(mine.length)})', null),
                        ('সক্রিয়', ProductStatus.active),
                        ('বিক্রি শেষ', ProductStatus.soldOut),
                        ('সাময়িক বন্ধ', ProductStatus.paused),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(label),
                            selected: _status == s,
                            onSelected: (_) => setState(() => _status = s),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? EmptyState(
                          emoji: '📦',
                          title: 'এখানে কোনো পণ্য নেই',
                          message: 'নতুন পণ্য যোগ করে বিক্রি শুরু করুন।',
                          actions: [
                            FilledButton(
                              onPressed: () => context.push('/add-product'),
                              child: const Text('পণ্য যোগ করুন'),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          itemCount: list.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => MyProductTile(product: list[i]),
                        ),
                ),
              ],
            ),
    );
  }
}
