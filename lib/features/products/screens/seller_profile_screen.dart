import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/states.dart';
import '../../authentication/auth_controller.dart';
import '../../chat/chat_controller.dart';
import '../products_controller.dart';
import '../widgets/product_actions.dart';
import '../widgets/product_card.dart';

class SellerProfileScreen extends ConsumerWidget {
  const SellerProfileScreen({super.key, required this.sellerId});
  final String sellerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellersAsync = ref.watch(sellersProvider);
    final seller = ref.watch(sellerByIdProvider(sellerId));
    final user = ref.watch(authControllerProvider);
    final isMe = sellerId == AppConstants.currentUserId;
    final products = (ref.watch(activeProductsProvider).asData?.value ?? [])
        .where((p) => p.sellerId == sellerId)
        .toList();
    final reviews = ref.watch(sellerReviewsProvider(sellerId)).asData?.value ?? [];
    final t = Theme.of(context).textTheme;

    if (sellersAsync.isLoading) {
      return const Scaffold(body: LoadingView());
    }
    if (seller == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(emoji: '🏪', title: 'বিক্রেতার তথ্য পাওয়া যায়নি'),
      );
    }
    final name = isMe ? (user?.name ?? seller.name) : seller.name;

    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              color: AppColors.surface,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  AppAvatar(
                      url: isMe ? user?.avatarUrl ?? seller.avatarUrl : seller.avatarUrl,
                      size: 88,
                      name: name),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(name,
                            style: t.titleLarge, textAlign: TextAlign.center),
                      ),
                      if (seller.isVerified)
                        const Padding(
                          padding: EdgeInsets.only(left: 6),
                          child: Icon(Icons.verified_rounded,
                              color: AppColors.info, size: 20),
                        ),
                    ],
                  ),
                  if (seller.businessType.isNotEmpty)
                    Text(seller.businessType, style: t.bodySmall),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 16, color: AppColors.textMuted),
                      Text(' ${seller.locationLabel}', style: t.bodyMedium),
                    ],
                  ),
                  if (seller.bio.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(seller.bio,
                        textAlign: TextAlign.center, style: t.bodyMedium),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _Stat(
                          value: Bn.digits(seller.rating.toStringAsFixed(1)),
                          label: 'রেটিং',
                          icon: Icons.star_rounded),
                      _Stat(
                          value: Bn.digits(products.length),
                          label: 'পণ্য',
                          icon: Icons.inventory_2_outlined),
                      _Stat(
                          value: Bn.digits(seller.totalSales),
                          label: 'বিক্রি',
                          icon: Icons.shopping_bag_outlined),
                      _Stat(
                          value: Bn.digits(seller.reviewCount),
                          label: 'রিভিউ',
                          icon: Icons.reviews_outlined),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('সদস্য: ${Bn.date(seller.joinedAt)} থেকে',
                      style: t.bodySmall),
                  if (!isMe) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                confirmAndCall(context, seller.name, seller.phone),
                            icon: const Icon(Icons.call_rounded),
                            label: const Text('কল করুন'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final conv = await ref
                                  .read(chatControllerProvider.notifier)
                                  .start(
                                    otherUserId: seller.id,
                                    otherName: seller.name,
                                    otherAvatar: seller.avatarUrl,
                                  );
                              if (context.mounted) {
                                context.push('/chat/${conv.id}');
                              }
                            },
                            icon: const Icon(Icons.chat_bubble_outline_rounded),
                            label: const Text('বার্তা পাঠান'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SectionHeader(
                title: 'বিক্রেতার পণ্য (${Bn.digits(products.length)})'),
          ),
          if (products.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(
                  compact: true, emoji: '📦', title: 'এখনো কোনো সক্রিয় পণ্য নেই'),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                gridDelegate: productGridDelegate(context),
                delegate: SliverChildBuilderDelegate(
                  (_, i) => ProductCard(product: products[i]),
                  childCount: products.length,
                ),
              ),
            ),
          if (reviews.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SectionHeader(title: 'রিভিউ')),
            SliverList.separated(
              itemCount: reviews.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final r = reviews[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SurfaceCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                                child: Text(r.reviewerName, style: t.titleSmall)),
                            RatingStars(rating: r.rating),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(r.comment, style: t.bodyMedium),
                        Text(Bn.relative(r.createdAt), style: t.bodySmall),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.icon});
  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(height: 2),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
