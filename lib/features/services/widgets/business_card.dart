import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/service.dart';
import '../../location/location_controller.dart';
import '../services_controller.dart';

class ServiceEmoji extends StatelessWidget {
  const ServiceEmoji(this.emoji, {super.key, this.size = 56});
  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
        child: Text(emoji,
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: size * 0.48)),
      );
}

/// The owner's photo, or the emoji of what they do.
class BusinessPhoto extends ConsumerWidget {
  const BusinessPhoto(this.business, {super.key, this.size = 56});
  final Business business;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emoji =
        ref.watch(serviceCategoryByIdProvider(business.categoryId))?.emoji ??
            '🛠️';
    return business.photo.isEmpty
        ? ServiceEmoji(emoji, size: size)
        : AppImage(business.photo,
            width: size,
            height: size,
            borderRadius: BorderRadius.circular(Radii.lg),
            fallbackEmoji: emoji);
  }
}

/// "★ ৪.৭ (১৩২) • ১.২ কিলোমিটার দূরে"
class BusinessMeta extends ConsumerWidget {
  const BusinessMeta(this.business, {super.key});
  final Business business;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = ref.watch(locationControllerProvider).location;
    final km = distanceToBusiness(loc, business);
    final t = Theme.of(context).textTheme;
    return Wrap(
      spacing: 8,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star_rounded, size: 16, color: AppColors.secondary),
            const SizedBox(width: 2),
            Text(
              business.reviewCount == 0
                  ? 'নতুন'
                  : '${Bn.digits(business.rating)} (${Bn.digits(business.reviewCount)})',
              style: t.bodySmall,
            ),
          ],
        ),
        Text(
          km == null
              ? business.locationLabel
              : Bn.distance(km, approximate: loc!.isApproximate),
          style: t.bodySmall,
        ),
      ],
    );
  }
}

class BusinessCard extends ConsumerWidget {
  const BusinessCard({super.key, required this.business});
  final Business business;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = business;
    final cat = ref.watch(serviceCategoryByIdProvider(b.categoryId));
    final t = Theme.of(context).textTheme;
    final price = b.startingPrice;
    return SurfaceCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push('/business/${b.id}'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BusinessPhoto(b),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(b.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSmall),
                    ),
                    if (b.isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified_rounded,
                          size: 16, color: AppColors.info),
                    ],
                  ],
                ),
                Text(
                  b.ownerId == AppConstants.currentUserId
                      ? '${cat?.name ?? ''} • আপনার ব্যবসা'
                      : cat?.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall,
                ),
                if (!b.isOpen)
                  Text('এখন বন্ধ, গ্রাহক দেখছেন না',
                      style: t.bodySmall?.copyWith(color: AppColors.error)),
                const SizedBox(height: 2),
                BusinessMeta(b),
                if (price != null) ...[
                  const SizedBox(height: 4),
                  Text('${Bn.currency(price)} থেকে শুরু',
                      style: t.titleSmall
                          ?.copyWith(color: AppColors.primaryDark)),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSubtle),
        ],
      ),
    );
  }
}
