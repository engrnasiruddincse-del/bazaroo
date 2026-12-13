import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/states.dart';
import '../../location/location_controller.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../../products/products_controller.dart';
import '../../products/widgets/product_card.dart';

/// "আপনার আশেপাশের পণ্য" – GPS-based nearby discovery.
class NearbySection extends ConsumerWidget {
  const NearbySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locState = ref.watch(locationControllerProvider);
    final loc = locState.location;
    final hasCoords = loc?.hasCoordinates ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          leading: const Text('📍', style: TextStyle(fontSize: 20)),
          title: 'আপনার আশেপাশের পণ্য',
          subtitle: !hasCoords
              ? 'লোকেশন চালু করলে কাছের পণ্য দেখাবে'
              : loc!.isGps
                  ? 'আপনার বর্তমান অবস্থানের কাছাকাছি পাওয়া যাচ্ছে'
                  : '${loc.shortLabel} এর কাছাকাছি (আনুমানিক দূরত্ব)',
          onSeeAll: hasCoords
              ? () => context.push('/products?section=nearby')
              : null,
        ),
        if (!hasCoords)
          _EnableLocationCard(loading: locState.isLoading)
        else ...[
          const DistanceFilterChips(),
          const SizedBox(height: 6),
          const _NearbyList(),
        ],
      ],
    );
  }
}

class DistanceFilterChips extends ConsumerWidget {
  const DistanceFilterChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(distanceFilterProvider);
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: AppConstants.distanceFilters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final km = AppConstants.distanceFilters[i];
          final isSel = km == selected;
          return ChoiceChip(
            label: Text(Bn.distanceLabel(km)),
            selected: isSel,
            showCheckmark: false,
            avatar: isSel
                ? const Icon(Icons.check_rounded,
                    size: 16, color: AppColors.primaryDark)
                : null,
            labelStyle: TextStyle(
              fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
              color: isSel ? AppColors.primaryDark : AppColors.text,
            ),
            onSelected: (_) =>
                ref.read(distanceFilterProvider.notifier).set(km),
          );
        },
      ),
    );
  }
}

class _NearbyList extends ConsumerWidget {
  const _NearbyList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nearby = ref.watch(nearbyProductsProvider);
    return nearby.when(
      loading: () => const ProductCarouselSkeleton(),
      error: (e, _) => ErrorState(
        error: e,
        onRetry: () => ref.read(productsControllerProvider.notifier).refresh(),
      ),
      data: (list) {
        if (list.isEmpty) return const NearbyEmptyState();
        return ProductCarousel(products: list.take(12).toList());
      },
    );
  }
}

/// Empty state with "দূরত্ব বাড়ান" / "সারা দেশের পণ্য দেখুন".
class NearbyEmptyState extends ConsumerWidget {
  const NearbyEmptyState({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(distanceFilterProvider);
    final filters = AppConstants.distanceFilters;
    final idx = filters.indexOf(current);
    final next = idx >= 0 && idx < filters.length - 1 ? filters[idx + 1] : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SurfaceCard(
        child: EmptyState(
          compact: true,
          emoji: '🔍',
          title: 'আপনার আশেপাশে এখনো কোনো পণ্য পাওয়া যায়নি।',
          message: current == null
              ? null
              : '${Bn.distanceLabel(current)} এর মধ্যে কোনো বিক্রেতা নেই।',
          actions: [
            if (current != null)
              FilledButton.icon(
                onPressed: () =>
                    ref.read(distanceFilterProvider.notifier).set(next),
                icon: const Icon(Icons.zoom_out_map_rounded, size: 18),
                label: const Text('দূরত্ব বাড়ান'),
              ),
            OutlinedButton(
              onPressed: () =>
                  context.push('/products?section=nationwide'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              child: const Text('সারা দেশের পণ্য দেখুন'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnableLocationCard extends ConsumerWidget {
  const _EnableLocationCard({required this.loading});
  final bool loading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(locationControllerProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                      color: AppColors.primaryLight, shape: BoxShape.circle),
                  child: const Icon(Icons.location_searching_rounded,
                      color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'আপনার কাছের বিক্রেতাদের পণ্য দেখতে লোকেশন চালু করুন অথবা এলাকা নির্বাচন করুন।',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            if (state.errorMessage != null) ...[
              const SizedBox(height: 10),
              LocationErrorPanel(
                status: state.status,
                onRetry: () => ref
                    .read(locationControllerProvider.notifier)
                    .useCurrentLocation(),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 46)),
                    onPressed: loading
                        ? null
                        : () => ref
                            .read(locationControllerProvider.notifier)
                            .useCurrentLocation(),
                    icon: loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.my_location_rounded, size: 18),
                    label: const Text('লোকেশন চালু করুন'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46)),
                    onPressed: () => showLocationPicker(context),
                    child: const Text('এলাকা বাছুন'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
