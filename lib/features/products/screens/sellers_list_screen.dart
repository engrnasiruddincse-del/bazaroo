import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/states.dart';
import '../../home/home_providers.dart';
import '../products_controller.dart';

class SellersListScreen extends ConsumerWidget {
  const SellersListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellers = ref.watch(popularSellersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('জনপ্রিয় বিক্রেতা')),
      body: sellers.when(
        loading: () => const LoadingView(),
        error: (e, _) =>
            ErrorState(error: e, onRetry: () => ref.invalidate(sellersProvider)),
        data: (list) => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final s = list[i];
            return SurfaceCard(
              padding: const EdgeInsets.all(12),
              onTap: () => context.push('/seller/${s.id}'),
              child: Row(
                children: [
                  AppAvatar(url: s.avatarUrl, size: 54, name: s.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(s.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall),
                            ),
                            if (s.isVerified)
                              const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(Icons.verified_rounded,
                                    size: 16, color: AppColors.info),
                              ),
                          ],
                        ),
                        Text('${s.businessType} • ${s.locationLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            RatingStars(rating: s.rating),
                            Text(
                                '  ${Bn.digits(s.rating.toStringAsFixed(1))} (${Bn.digits(s.reviewCount)})',
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
