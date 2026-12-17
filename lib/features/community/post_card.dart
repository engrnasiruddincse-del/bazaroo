import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/category_visuals.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/photo_viewer.dart';
import '../../data/models/post.dart';
import '../chat/widgets/chat_icon_button.dart';
import '../authentication/require_login.dart';
import '../products/products_controller.dart';
import 'community_controller.dart';

/// Edge-to-edge feed post.
class PostCard extends ConsumerWidget {
  const PostCard({super.key, required this.post, this.full = false});
  final Post post;

  /// Full text and no tap target, as used on the post's own page.
  final bool full;

  Future<void> _menu(BuildContext context, WidgetRef ref, String action) async {
    final c = ref.read(communityControllerProvider.notifier);
    if (action == 'delete') {
      final ok = await showConfirmDialog(context,
          title: 'পোস্ট মুছবেন?',
          message: 'মুছে ফেললে আর ফেরত আনা যাবে না।',
          destructive: true);
      if (!ok) return;
    }
    // The card may leave the feed below, so take what is needed first.
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (full) context.pop();
    await (action == 'delete' ? c.delete(post.id) : c.hide(post.id));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(switch (action) {
        'delete' => 'পোস্ট মুছে ফেলা হয়েছে',
        'report' => 'রিপোর্ট নেওয়া হয়েছে, পোস্টটি আর দেখাবে না',
        _ => 'পোস্টটি লুকানো হয়েছে',
      })));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = post;
    final t = Theme.of(context).textTheme;
    final mine = p.authorId == AppConstants.currentUserId;
    final following = ref.watch(followsControllerProvider).contains(p.authorId);
    final product = p.productId == null
        ? null
        : ref.watch(productByIdProvider(p.productId!));
    void profile() => context.push('/seller/${p.authorId}');
    void open() => context.push('/post/${p.id}');

    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: full ? null : open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 4, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: profile,
                    child: AppAvatar(
                        url: p.authorAvatar, name: p.authorName, size: 48),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: GestureDetector(
                                onTap: profile,
                                child: Text(p.authorName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.titleMedium),
                              ),
                            ),
                            if (!mine)
                              InkWell(
                                onTap: () {
                                  if (!requireLogin(context, ref)) return;
                                  ref
                                      .read(followsControllerProvider.notifier)
                                      .toggle(p.authorId);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  child: Text(
                                    following ? 'ফলো করছেন' : 'ফলো করুন',
                                    style: t.titleSmall?.copyWith(
                                        color: following
                                            ? AppColors.textMuted
                                            : AppColors.info),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Text(
                          [
                            if (p.locationLabel.isNotEmpty) p.locationLabel,
                            Bn.relative(p.createdAt),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'আরও',
                    icon: const Icon(Icons.more_horiz_rounded,
                        color: AppColors.textMuted),
                    onSelected: (a) => _menu(context, ref, a),
                    itemBuilder: (_) => [
                      if (mine)
                        const PopupMenuItem(
                            value: 'delete', child: Text('মুছুন'))
                      else ...[
                        const PopupMenuItem(
                            value: 'hide', child: Text('লুকান')),
                        const PopupMenuItem(
                            value: 'report', child: Text('রিপোর্ট করুন')),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.type != PostType.general) ...[
                    StatusChip(label: p.type.label, color: p.type.color),
                    const SizedBox(height: 6),
                  ],
                  Text(p.text,
                      maxLines: full ? null : 5,
                      overflow: full ? null : TextOverflow.ellipsis,
                      style: p.image.isEmpty && p.text.length < 90
                          ? t.titleLarge?.copyWith(fontWeight: FontWeight.w500)
                          : t.bodyLarge),
                ],
              ),
            ),
            if (p.image.isNotEmpty)
              GestureDetector(
                onTap: () => showPhoto(context, p.image),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: AppImage(p.image,
                      width: double.infinity, fallbackEmoji: '🖼️'),
                ),
              ),
            if (product != null)
              InkWell(
                onTap: () => context.push('/product/${product.id}'),
                child: Container(
                  color: AppColors.surfaceMuted,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      AppImage(product.primaryImage,
                          width: 48,
                          height: 48,
                          borderRadius: BorderRadius.circular(Radii.sm),
                          fallbackEmoji: emojiFor(product.categoryId)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                            '${product.name}\n${Bn.currency(product.price)} / ${product.unit}',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis),
                      ),
                      const Text('দেখুন',
                          style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            if (p.likes > 0 || p.comments.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    if (p.likes > 0) ...[
                      const Icon(Icons.favorite_rounded,
                          color: AppColors.error, size: 16),
                      const SizedBox(width: 4),
                      Text(Bn.digits(p.likes), style: t.bodySmall),
                    ],
                    const Spacer(),
                    if (p.comments.isNotEmpty)
                      Text('${Bn.digits(p.comments.length)}টি মন্তব্য',
                          style: t.bodySmall),
                  ],
                ),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Divider(),
            ),
            Row(
              children: [
                _Action(
                  icon: p.likedByMe
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  label: 'লাইক',
                  color: p.likedByMe ? AppColors.error : AppColors.textMuted,
                  onTap: () {
                    if (!requireLogin(context, ref)) return;
                    ref
                        .read(communityControllerProvider.notifier)
                        .toggleLike(p);
                  },
                ),
                if (!full)
                  _Action(
                      icon: Icons.mode_comment_outlined,
                      label: 'মন্তব্য',
                      onTap: open),
                if (!mine)
                  _Action(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'মেসেজ',
                    onTap: () => openChatWith(context, ref,
                        userId: p.authorId,
                        name: p.authorName,
                        avatar: p.authorAvatar),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.textMuted,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 21, color: color),
                  const SizedBox(width: 6),
                  Text(label,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(color: color)),
                ],
              ),
            ),
          ),
        ),
      );
}
