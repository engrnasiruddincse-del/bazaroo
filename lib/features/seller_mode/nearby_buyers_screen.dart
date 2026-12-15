import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/states.dart';
import '../../data/models/post.dart';
import '../chat/widgets/chat_icon_button.dart';
import '../community/community_controller.dart';
import '../location/location_controller.dart';
import '../products/products_controller.dart';
import '../products/widgets/product_actions.dart';

/// People who posted that they need something, own district first.
class NearbyBuyersScreen extends ConsumerWidget {
  const NearbyBuyersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final district = ref.watch(locationControllerProvider).location?.district;
    return Scaffold(
      appBar: AppBar(title: const Text('কাছের ক্রেতা')),
      body: ref.watch(communityControllerProvider).when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(communityControllerProvider)),
            data: (posts) {
              final needs = posts
                  .where((p) =>
                      p.type == PostType.need &&
                      p.authorId != AppConstants.currentUserId)
                  .toList();
              final near = needs
                  .where((p) => district != null && p.district == district)
                  .toList();
              final far = needs.where((p) => !near.contains(p)).toList();
              if (needs.isEmpty) {
                return const EmptyState(
                  emoji: '🛒',
                  title: 'এখন কেউ কিছু খুঁজছেন না',
                  message: 'কেউ "লাগবে" লিখে পোস্ট করলে এখানে দেখাবে।',
                );
              }
              return ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  if (near.isNotEmpty) ...[
                    SectionHeader(title: 'আপনার জেলায় ($district)'),
                    for (final p in near) _BuyerCard(post: p),
                  ],
                  if (far.isNotEmpty) ...[
                    SectionHeader(
                        title: near.isEmpty ? 'যারা কিনতে চান' : 'অন্য এলাকায়'),
                    for (final p in far) _BuyerCard(post: p),
                  ],
                ],
              );
            },
          ),
    );
  }
}

class _BuyerCard extends ConsumerWidget {
  const _BuyerCard({required this.post});
  final Post post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = post;
    final t = Theme.of(context).textTheme;
    final phone = ref.watch(sellerByIdProvider(p.authorId))?.phone ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: SurfaceCard(
        onTap: () => context.push('/post/${p.id}'),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppAvatar(url: p.authorAvatar, name: p.authorName, size: 46),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.authorName, style: t.titleSmall),
                      Text('${p.locationLabel} · ${Bn.relative(p.createdAt)}',
                          style: t.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(p.text, style: t.bodyLarge),
            const SizedBox(height: 10),
            Row(
              children: [
                if (phone.isNotEmpty) ...[
                  Expanded(
                    child: FilledButton.icon(
                      style: _style,
                      onPressed: () =>
                          openDialer(context, p.authorName, phone),
                      icon: const Icon(Icons.call_rounded, size: 20),
                      label: const Text('কল'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton.tonalIcon(
                    style: _style.copyWith(
                        backgroundColor:
                            const WidgetStatePropertyAll(AppColors.primaryLight),
                        foregroundColor:
                            const WidgetStatePropertyAll(AppColors.primaryDark)),
                    onPressed: () => openChatWith(context, ref,
                        userId: p.authorId,
                        name: p.authorName,
                        avatar: p.authorAvatar),
                    icon: const Icon(Icons.chat_bubble_outline_rounded,
                        size: 20),
                    label: const Text('মেসেজ'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static final _style =
      FilledButton.styleFrom(minimumSize: const Size(0, 48));
}
