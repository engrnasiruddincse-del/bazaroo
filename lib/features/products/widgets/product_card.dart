import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/category_visuals.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/product.dart';
import '../../favorites/favorites_controller.dart';
import '../../location/location_controller.dart';

/// Distance from the user's selected location, or null.
class _Distance {
  static (double?, bool) of(WidgetRef ref, Product p) {
    final loc = ref.watch(locationControllerProvider).location;
    final km = distanceToProduct(loc, p);
    final approx = (loc?.isApproximate ?? false) || p.isApproximateLocation;
    return (km, approx);
  }
}

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.productId, this.size = 20,
      this.filledBackground = true});

  final String productId;
  final double size;
  final bool filledBackground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = ref.watch(
        favoritesControllerProvider.select((s) => s.contains(productId)));
    return Semantics(
      button: true,
      label: isFav ? 'পছন্দের তালিকা থেকে সরান' : 'পছন্দের তালিকায় যোগ করুন',
      child: Material(
        color: filledBackground ? Colors.white : Colors.transparent,
        shape: const CircleBorder(),
        elevation: filledBackground ? 1 : 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            final added = ref
                .read(favoritesControllerProvider.notifier)
                .toggle(productId);
            showAppSnack(
              context,
              added ? 'পছন্দের তালিকায় যোগ হয়েছে' : 'পছন্দের তালিকা থেকে সরানো হয়েছে',
              kind: added ? SnackKind.success : SnackKind.info,
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(
                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                key: ValueKey(isFav),
                size: size,
                color: isFav ? AppColors.error : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DistanceBadge extends StatelessWidget {
  const DistanceBadge({super.key, required this.km, this.approximate = false,
      this.dense = false});

  final double km;
  final bool approximate;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 6 : 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primaryDark.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.near_me_rounded, size: 12, color: Colors.white),
          const SizedBox(width: 3),
          Text(
            Bn.distance(km, approximate: approximate),
            style: const TextStyle(
                color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

String _priceUnit(Product p) => '${Bn.currency(p.price)}/${p.unit}';

/// Vertical card used in grids and horizontal carousels.
class ProductCard extends ConsumerWidget {
  const ProductCard({super.key, required this.product, this.width});

  final Product product;
  final double? width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final (km, approx) = _Distance.of(ref, product);
    final emoji = emojiFor(product.categoryId);

    return Container(
      width: width,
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
          onTap: () => context.push('/product/${product.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image takes the remaining height so the text never overflows.
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppImage(product.primaryImage, fallbackEmoji: emoji),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: FavoriteButton(productId: product.id, size: 18),
                    ),
                    if (km != null)
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: DistanceBadge(
                            km: km, approximate: approx, dense: true),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: Bn.currency(product.price),
                          style: t.titleMedium?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700),
                        ),
                        TextSpan(
                          text: ' / ${product.unit}',
                          style: t.bodySmall,
                        ),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    _MetaRow(
                        icon: Icons.storefront_rounded,
                        text: product.sellerName),
                    const SizedBox(height: 2),
                    _MetaRow(
                        icon: Icons.location_on_outlined,
                        text: product.locationLabel),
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

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.textSubtle),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

/// Horizontal list tile layout.
class ProductListTile extends ConsumerWidget {
  const ProductListTile({super.key, required this.product, this.trailing});

  final Product product;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final (km, approx) = _Distance.of(ref, product);
    return Container(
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
          onTap: () => context.push('/product/${product.id}'),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppImage(
                  product.primaryImage,
                  width: 104,
                  height: 104,
                  borderRadius: BorderRadius.circular(Radii.md),
                  fallbackEmoji: emojiFor(product.categoryId),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(product.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: t.titleSmall),
                          ),
                          trailing ??
                              FavoriteButton(
                                  productId: product.id,
                                  size: 20,
                                  filledBackground: false),
                        ],
                      ),
                      Text(_priceUnit(product),
                          style: t.titleMedium?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      _MetaRow(
                          icon: Icons.storefront_rounded,
                          text: product.sellerName),
                      _MetaRow(
                          icon: Icons.location_on_outlined,
                          text: product.locationLabel),
                      if (km != null) ...[
                        const SizedBox(height: 4),
                        DistanceBadge(km: km, approximate: approx, dense: true),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal carousel of [ProductCard]s with skeleton & empty handling.
class ProductCarousel extends StatelessWidget {
  const ProductCarousel({super.key, required this.products});
  final List<Product> products;

  static const double cardWidth = 168;

  /// Card height grows with the user's font-size setting.
  static double heightFor(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return cardWidth / 1.15 + 112 * scale + 16;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: heightFor(context),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) =>
            ProductCard(product: products[i], width: cardWidth),
      ),
    );
  }
}

class ProductCarouselSkeleton extends StatelessWidget {
  const ProductCarouselSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: ProductCarousel.heightFor(context),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, _) => const SkeletonBox(
            width: ProductCarousel.cardWidth, height: 240, radius: 16),
      ),
    );
  }
}

/// Grid delegate tuned so cards never overflow on small phones.
SliverGridDelegate productGridDelegate(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  final columns = width > 600 ? 3 : 2;
  final cardWidth = (width - 32 - (columns - 1) * 12) / columns;
  // image (w/1.15) + text block, scaled with the system font size
  final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
  final cardHeight = cardWidth / 1.15 + 112 * scale;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: cardWidth / cardHeight,
  );
}
