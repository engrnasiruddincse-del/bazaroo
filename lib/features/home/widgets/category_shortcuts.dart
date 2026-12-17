import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/category_visuals.dart';
import '../../../core/widgets/states.dart';
import '../../products/products_controller.dart';

class CategoryShortcuts extends ConsumerWidget {
  const CategoryShortcuts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(shopCategoriesProvider);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return SizedBox(
      height: 74 + 32 * scale,
      child: cats.when(
        loading: () => ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: 6,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, _) =>
              const SkeletonBox(width: 64, height: 64, radius: 20),
        ),
        error: (e, _) => const Center(child: Text('ক্যাটাগরি আনা যায়নি')),
        data: (list) => ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final c = list[i];
            return SizedBox(
              width: 76,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => context.push(
                    '/products?category=${c.id}&title=${Uri.encodeComponent(c.name)}'),
                child: Column(
                  children: [
                    const SizedBox(height: 4),
                    CategoryBadge(category: c, size: 60),
                    const SizedBox(height: 6),
                    Text(
                      c.name,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
