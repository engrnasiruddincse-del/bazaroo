import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/category_visuals.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/product.dart';
import '../../../data/models/review.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../authentication/require_login.dart';
import '../../cart/cart_controller.dart';
import '../../cart/cart_screen.dart';
import '../../chat/chat_controller.dart';
import '../../location/location_controller.dart';
import '../products_controller.dart';
import '../reviews.dart';
import '../share_product.dart';
import '../widgets/product_actions.dart';
import '../widgets/product_card.dart';

class ProductDetailsScreen extends ConsumerWidget {
  const ProductDetailsScreen({super.key, required this.productId});
  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(productsControllerProvider);
    final product = ref.watch(productByIdProvider(productId));

    if (async.isLoading && product == null) {
      return const Scaffold(body: LoadingView(message: 'লোড হচ্ছে...'));
    }
    if (product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          emoji: '🫙',
          title: 'পণ্যটি পাওয়া যায়নি',
          message: 'পণ্যটি হয়তো মুছে ফেলা হয়েছে বা আর পাওয়া যাচ্ছে না।',
          actions: [
            FilledButton(
              onPressed: () => context.go('/home'),
              child: const Text('হোমে ফিরে যান'),
            ),
          ],
        ),
      );
    }
    return _DetailsView(product: product);
  }
}

class _DetailsView extends ConsumerStatefulWidget {
  const _DetailsView({required this.product});
  final Product product;

  @override
  ConsumerState<_DetailsView> createState() => _DetailsViewState();
}

class _DetailsViewState extends ConsumerState<_DetailsView> {
  int _page = 0;
  bool _startingChat = false;

  Product get p => widget.product;
  bool get _isMine => p.sellerId == AppConstants.currentUserId;

  void _addToCart() {
    ref.read(cartControllerProvider.notifier).add(p);
    final q = ref.read(cartControllerProvider)[p.id] ?? 1;
    showAppSnack(context, 'কার্টে আছে: ${Bn.number(q)} ${p.unit}',
        kind: SnackKind.success);
  }

  Future<void> _message() async {
    if (!requireLogin(context, ref)) return;
    final seller = ref.read(sellerByIdProvider(p.sellerId));
    setState(() => _startingChat = true);
    final conv = await ref.read(chatControllerProvider.notifier).start(
          otherUserId: p.sellerId,
          otherName: p.sellerName,
          otherAvatar: seller?.avatarUrl ?? '',
          productId: p.id,
        );
    if (!mounted) return;
    setState(() => _startingChat = false);
    context.push('/chat/${conv.id}');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final loc = ref.watch(locationControllerProvider).location;
    final km = distanceToProduct(loc, p);
    final approx = (loc?.isApproximate ?? false) || p.isApproximateLocation;
    final category = ref.watch(categoryByIdProvider(p.categoryId));
    final seller = ref.watch(sellerByIdProvider(p.sellerId));
    final reviews = ref.watch(sellerReviewsProvider(p.sellerId));
    final isDemo = ref.watch(appConfigProvider).isDemo;
    final similar = (ref.watch(buyableProductsProvider).asData?.value ?? [])
        .where((x) => x.categoryId == p.categoryId && x.id != p.id)
        .take(8)
        .toList();
    final images = p.images.isEmpty ? [''] : p.images;
    final phone = p.sellerPhone ?? seller?.phone;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: (MediaQuery.sizeOf(context).width * 0.8).clamp(220.0, 360.0),
            collapsedHeight: kToolbarHeight,
            pinned: true,
            backgroundColor: AppColors.surface,
            leading: const Padding(
              padding: EdgeInsets.all(6),
              child: _CircleBack(),
            ),
            actions: [
              _Circle(
                child: IconButton(
                  tooltip: 'শেয়ার করুন',
                  onPressed: () => shareProduct(context, p),
                  icon: const Icon(Icons.share_outlined, color: AppColors.text),
                ),
              ),
              const SizedBox(width: 6),
              const _Circle(child: CartIconButton(color: AppColors.text)),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: FavoriteButton(productId: p.id, size: 22),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: images.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (_, i) => AppImage(images[i],
                        fallbackEmoji: emojiFor(p.categoryId)),
                  ),
                  if (images.length > 1)
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(images.length, (i) {
                          final active = i == _page;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: active ? 18 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: active ? Colors.white : Colors.white54,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          );
                        }),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (category != null)
                        StatusChip(
                          label: '${emojiFor(category.iconKey)} ${category.name}',
                          color: Color(category.colorValue),
                        ),
                      if (p.status != ProductStatus.active)
                        StatusChip(label: p.status.label, color: AppColors.warning),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(p.name, style: t.headlineSmall),
                  const SizedBox(height: 6),
                  Text.rich(TextSpan(children: [
                    TextSpan(
                      text: Bn.currency(p.price),
                      style: t.headlineMedium
                          ?.copyWith(color: AppColors.primaryDark),
                    ),
                    TextSpan(text: '  / ${p.unit}', style: t.titleMedium?.copyWith(
                        color: AppColors.textMuted)),
                  ])),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _Info(
                          icon: Icons.inventory_2_outlined,
                          text: 'মজুদ: ${Bn.number(p.quantity)} ${p.unit}'),
                      _Info(
                          icon: Icons.schedule_rounded,
                          text: 'প্রকাশিত: ${Bn.relative(p.createdAt)}'),
                      _Info(
                          icon: Icons.visibility_outlined,
                          text: '${Bn.digits(p.views)} বার দেখা হয়েছে'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SurfaceCard(
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                          color: AppColors.primaryLight, shape: BoxShape.circle),
                      child: const Icon(Icons.location_on_rounded,
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [p.area, p.union, p.upazila, p.district]
                                .whereType<String>()
                                .where((s) => s.isNotEmpty)
                                .join(', '),
                            style: t.titleSmall,
                          ),
                          Text(
                            km != null
                                ? Bn.distance(km, approximate: approx)
                                : 'দূরত্ব জানতে লোকেশন চালু করুন',
                            style: t.bodyMedium?.copyWith(
                                color: km != null
                                    ? AppColors.primaryDark
                                    : AppColors.textMuted,
                                fontWeight: FontWeight.w600),
                          ),
                          if (isDemo && !_isMine && km != null)
                            Text('ডেমো বিক্রেতার নমুনা অবস্থান থেকে হিসাব করা',
                                style: t.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _Section(
              title: 'পণ্যের বিবরণ',
              child: Text(p.description.isEmpty ? 'কোনো বিবরণ দেওয়া হয়নি।' : p.description,
                  style: t.bodyLarge),
            ),
          ),
          SliverToBoxAdapter(
            child: _Section(
              title: 'বিক্রেতা',
              child: InkWell(
                onTap: () => context.push('/seller/${p.sellerId}'),
                child: Row(
                  children: [
                    AppAvatar(url: seller?.avatarUrl, size: 52, name: p.sellerName),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(p.sellerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.titleSmall),
                              ),
                              if (seller?.isVerified ?? false)
                                const Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  child: Icon(Icons.verified_rounded,
                                      size: 16, color: AppColors.info),
                                ),
                            ],
                          ),
                          if (seller != null)
                            Row(
                              children: [
                                RatingStars(rating: seller.rating),
                                Flexible(
                                  child: Text(
                                    '  ${Bn.digits(seller.rating.toStringAsFixed(1))} (${Bn.digits(seller.reviewCount)} রিভিউ)',
                                    style: t.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          Text(seller?.locationLabel ?? p.locationLabel,
                              style: t.bodySmall),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: reviews.maybeWhen(
              data: (list) => list.isEmpty
                  ? const SizedBox.shrink()
                  : _Section(
                      title: 'ক্রেতাদের মতামত',
                      child: Column(
                        children: [for (final r in list.take(3)) _ReviewTile(r)],
                      ),
                    ),
              orElse: () => const SizedBox.shrink(),
            ),
          ),
          if (!_isMine)
            SliverToBoxAdapter(
              child: Center(
                child: TextButton.icon(
                  onPressed: () => showReportSheet(context,
                      title: 'পণ্যটি রিপোর্ট করুন',
                      name: p.name,
                      targetId: p.id),
                  icon: const Icon(Icons.flag_outlined, color: AppColors.error),
                  label: const Text('পণ্যটি রিপোর্ট করুন',
                      style: TextStyle(color: AppColors.error)),
                ),
              ),
            ),
          if (similar.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: SectionHeader(
                title: 'একই ধরনের পণ্য',
                onSeeAll: () => context.push(
                    '/products?category=${p.categoryId}&title=${Uri.encodeComponent(category?.name ?? 'একই ধরনের পণ্য')}'),
              ),
            ),
            SliverToBoxAdapter(child: ProductCarousel(products: similar)),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
      ),
      bottomNavigationBar: _BottomBar(
        isMine: _isMine,
        startingChat: _startingChat,
        onCall: phone == null
            ? null
            : () => openDialer(context, p.sellerName, phone),
        onMessage: _message,
        onCart: canOrder(p) ? _addToCart : null,
        onOrder: canOrder(p)
            ? () => showCheckoutSheet(
                context, ref, [(product: p, quantity: 1)])
            : null,
        onEdit: () => context.push('/edit-product/${p.id}'),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.isMine,
    required this.startingChat,
    required this.onCall,
    required this.onMessage,
    required this.onCart,
    required this.onOrder,
    required this.onEdit,
  });

  final bool isMine;
  final bool startingChat;
  final VoidCallback? onCall;
  final VoidCallback onMessage;
  final VoidCallback? onCart;
  final VoidCallback? onOrder;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -3)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: isMine
              ? SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('পণ্য সম্পাদনা করুন'),
                  ),
                )
              : Row(
                  children: [
                    _SquareAction(
                      icon: Icons.call_rounded,
                      label: 'কল করুন',
                      tooltip: 'বিক্রেতাকে কল করুন',
                      onTap: onCall,
                    ),
                    const SizedBox(width: 8),
                    _SquareAction(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: 'মেসেজ',
                      tooltip: 'মেসেজ পাঠান',
                      onTap: startingChat ? null : onMessage,
                    ),
                    const SizedBox(width: 8),
                    _SquareAction(
                      icon: Icons.add_shopping_cart_rounded,
                      label: 'কার্টে',
                      tooltip: 'কার্টে রাখুন',
                      onTap: onCart,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8)),
                        onPressed: onOrder,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(onOrder == null
                              ? 'পাওয়া যাচ্ছে না'
                              : 'অর্ডার করুন'),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SquareAction extends StatelessWidget {
  const _SquareAction({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(Radii.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.md),
          onTap: onTap,
          child: SizedBox(
            width: 56,
            height: 52,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: AppColors.primaryDark, size: 22),
                Text(label,
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// White disc that keeps an app-bar button readable over the photo.
class _Circle extends StatelessWidget {
  const _Circle({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox.square(
          dimension: 42,
          child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              elevation: 1,
              child: child),
        ),
      );
}

class _CircleBack extends StatelessWidget {
  const _CircleBack();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 1,
      child: IconButton(
        tooltip: 'ফিরে যান',
        icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
        onPressed: () =>
            context.canPop() ? context.pop() : context.go('/home'),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 4),
        Text(text, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile(this.r);
  final Review r;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppAvatar(url: null, size: 36, name: r.reviewerName),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(r.reviewerName, style: t.titleSmall)),
                    Text(Bn.relative(r.createdAt), style: t.bodySmall),
                  ],
                ),
                RatingStars(rating: r.rating, size: 13),
                const SizedBox(height: 2),
                Text(r.comment, style: t.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
