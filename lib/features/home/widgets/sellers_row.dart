import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/seller.dart';
import '../home_providers.dart';

class PopularSellersRow extends ConsumerWidget {
  const PopularSellersRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellers = ref.watch(popularSellersProvider);
    return SizedBox(
      height: 168,
      child: sellers.when(
        loading: () => ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          itemCount: 4,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, _) =>
              const SkeletonBox(width: 128, height: 156, radius: 16),
        ),
        error: (e, _) => const Center(child: Text('বিক্রেতার তথ্য আনা যায়নি')),
        data: (list) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          scrollDirection: Axis.horizontal,
          itemCount: list.take(10).length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => SellerCard(seller: list[i]),
        ),
      ),
    );
  }
}

class SellerCard extends StatelessWidget {
  const SellerCard({super.key, required this.seller});
  final Seller seller;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: 128,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(Radii.lg),
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(Radii.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/seller/${seller.id}'),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Stack(
                  children: [
                    AppAvatar(url: seller.avatarUrl, size: 60, name: seller.name),
                    if (seller.isVerified)
                      const Positioned(
                        right: 0,
                        bottom: 0,
                        child: Icon(Icons.verified_rounded,
                            size: 18, color: AppColors.info),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(seller.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall),
                Text(seller.district,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 15, color: AppColors.secondary),
                    Text(' ${Bn.digits(seller.rating.toStringAsFixed(1))}',
                        style: t.labelMedium),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
