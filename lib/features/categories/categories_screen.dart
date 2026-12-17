import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/category_visuals.dart';
import '../../core/widgets/pastel_tile.dart';
import '../../core/widgets/states.dart';
import '../../data/models/category.dart';
import '../products/products_controller.dart';

/// The market: ways into the catalogue, then every category.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(shopCategoriesProvider);
    final products = ref.watch(activeProductsProvider).asData?.value ?? [];
    return Scaffold(
      appBar: AppBar(
        title: const Text('বাজার'),
        actions: [
          IconButton(
            tooltip: 'খুঁজুন',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      body: cats.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(categoriesProvider),
        ),
        data: (list) => CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final (icon, label, route) in const [
                      (
                        Icons.fiber_new_rounded,
                        'নতুন পণ্য',
                        '/products?section=newest',
                      ),
                      (
                        Icons.public_rounded,
                        'সারা দেশের পণ্য',
                        '/products?section=nationwide',
                      ),
                      (Icons.storefront_rounded, 'বিক্রেতা', '/sellers'),
                    ])
                      ActionChip(
                        avatar: Icon(icon, size: 18, color: AppColors.primary),
                        label: Text(label),
                        onPressed: () => context.push(route),
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent:
                      112 +
                      66 *
                          MediaQuery.textScalerOf(context)
                              .scale(1)
                              .clamp(1.0, 2.0),
                ),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final c = list[i];
                  final count = products
                      .where((p) => p.categoryId == c.id)
                      .length;
                  return _CategoryTile(
                    category: c,
                    count: count,
                    color: pastels[i % pastels.length],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.count,
    required this.color,
  });
  final Category category;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(Radii.xl),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(
          '/products?category=${category.id}&title=${Uri.encodeComponent(category.name)}',
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              AppImage(
                category.imageUrl ?? '',
                height: 92,
                width: double.infinity,
                borderRadius: BorderRadius.circular(Radii.lg),
                fallbackEmoji: emojiFor(category.iconKey),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      category.name,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall?.copyWith(height: 1.25),
                    ),
                    Text(
                      count == 0
                          ? 'এখনো পণ্য নেই'
                          : '${Bn.digits(count)}টি পণ্য',
                      style: t.bodySmall?.copyWith(height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
