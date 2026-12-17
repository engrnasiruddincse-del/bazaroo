import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/image_picker_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/photo_viewer.dart';
import '../../../core/widgets/segmented_tabs.dart';
import '../../../core/widgets/states.dart';
import '../../authentication/auth_controller.dart';
import '../../authentication/require_login.dart';
import '../../chat/widgets/chat_icon_button.dart';
import '../../community/community_controller.dart';
import '../../community/post_card.dart';
import '../../location/location_controller.dart';
import '../products_controller.dart';
import '../reviews.dart';
import '../widgets/product_actions.dart';
import '../widgets/product_card.dart';

/// A person's public page: cover, photo, follow/message/call, then their
/// posts, photos, products and reviews. Also shows the user their own page.
class SellerProfileScreen extends ConsumerStatefulWidget {
  const SellerProfileScreen({super.key, required this.sellerId});
  final String sellerId;

  @override
  ConsumerState<SellerProfileScreen> createState() =>
      _SellerProfileScreenState();
}

class _SellerProfileScreenState extends ConsumerState<SellerProfileScreen> {
  int _tab = 0;

  Future<void> _changeCover() async {
    try {
      final path = await ImagePickerService().pickOne();
      if (path != null && mounted) {
        await ref.read(coverPhotoProvider.notifier).set(path);
      }
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.sellerId;
    final seller = ref.watch(sellerByIdProvider(id));
    if (seller == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ref.watch(sellersProvider).isLoading
            ? const LoadingView()
            : const EmptyState(emoji: '👤', title: 'প্রোফাইল পাওয়া যায়নি'),
      );
    }
    final user = ref.watch(authControllerProvider);
    final isMe = id == AppConstants.currentUserId;
    final products = (ref.watch(activeProductsProvider).asData?.value ?? [])
        .where((p) => p.sellerId == id)
        .toList();
    final posts = ref.watch(postsByAuthorProvider(id));
    final photos = posts.where((p) => p.image.isNotEmpty).toList();
    final reviews = ref.watch(sellerReviewsProvider(id)).asData?.value ?? [];
    final following = ref.watch(followsControllerProvider).contains(id);
    final t = Theme.of(context).textTheme;

    final name = isMe ? user?.name ?? seller.name : seller.name;
    final avatar = isMe ? user?.avatarUrl ?? '' : seller.avatarUrl;
    final place = isMe
        ? ref.watch(locationControllerProvider).location?.shortLabel ??
            seller.locationLabel
        : seller.locationLabel;
    final cover = isMe
        ? ref.watch(coverPhotoProvider)
        : products.firstOrNull?.primaryImage ?? photos.firstOrNull?.image ?? '';

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 232,
          child: Stack(
            children: [
              Positioned(
                left: 16,
                right: 16,
                top: 4,
                height: 172,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: cover.isEmpty
                      ? const DecoratedBox(
                          decoration: BoxDecoration(
                              gradient: AppColors.gradientPrimary))
                      : GestureDetector(
                          onTap: () => showPhoto(context, cover),
                          child: AppImage(cover, width: double.infinity),
                        ),
                ),
              ),
              Positioned(
                left: 34,
                bottom: 0,
                child: GestureDetector(
                  onTap:
                      avatar.isEmpty ? null : () => showPhoto(context, avatar),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                        color: AppColors.surface, shape: BoxShape.circle),
                    child: AppAvatar(url: avatar, name: name, size: 118),
                  ),
                ),
              ),
              if (isMe)
                Positioned(
                  right: 26,
                  top: 120,
                  child: IconButton.filledTonal(
                    tooltip: 'কভার ছবি বদলান',
                    style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.text),
                    onPressed: _changeCover,
                    icon: const Icon(Icons.photo_camera_rounded),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(child: Text(name, style: t.headlineMedium)),
                  if (seller.isVerified && !isMe)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Icon(Icons.verified_rounded,
                          color: AppColors.info, size: 22),
                    ),
                ],
              ),
              if (seller.bio.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(seller.bio, style: t.bodyLarge),
              ],
              const SizedBox(height: 6),
              for (final (icon, text) in [
                if (seller.businessType.isNotEmpty && !isMe)
                  (Icons.work_outline_rounded, seller.businessType),
                (Icons.location_on_outlined, place),
                (
                  Icons.calendar_month_outlined,
                  'যোগ দিয়েছেন ${Bn.date(isMe ? user?.joinedAt ?? seller.joinedAt : seller.joinedAt)}'
                ),
              ])
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: AppColors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(text,
                            style: t.bodyMedium
                                ?.copyWith(color: AppColors.textMuted)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: isMe
                        ? _PillButton(
                            label: 'পোস্ট করুন',
                            onPressed: () => context.push('/new-post'))
                        : _PillButton(
                            label: following ? 'ফলো করছেন' : 'ফলো করুন',
                            filled: !following,
                            onPressed: () {
                              if (!requireLogin(context, ref)) return;
                              ref
                                  .read(followsControllerProvider.notifier)
                                  .toggle(id);
                            }),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PillButton(
                      label: isMe ? 'সম্পাদনা' : 'মেসেজ',
                      filled: false,
                      onPressed: isMe
                          ? () => context.push('/edit-profile')
                          : () => openChatWith(context, ref,
                              userId: id, name: name, avatar: avatar),
                    ),
                  ),
                  if (!isMe) ...[
                    const SizedBox(width: 10),
                    IconButton.filledTonal(
                      tooltip: 'কল করুন',
                      style: IconButton.styleFrom(
                          fixedSize: const Size(50, 50),
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: AppColors.primaryDark),
                      onPressed: () =>
                          openDialer(context, seller.name, seller.phone),
                      icon: const Icon(Icons.call_outlined),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(Radii.xl),
                ),
                child: Row(
                  children: [
                    _Stat(Bn.digits(seller.followers + (following ? 1 : 0)),
                        'ফলোয়ার'),
                    _Stat(Bn.digits(seller.totalSales), 'বিক্রি'),
                    _Stat('${Bn.digits(seller.rating.toStringAsFixed(1))} ★',
                        '${Bn.digits(seller.reviewCount)} রিভিউ'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SegmentedTabs(
                labels: const ['পোস্ট', 'ছবি', 'পণ্য', 'রিভিউ'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );

    Widget empty(String emoji, String title) => SliverToBoxAdapter(
        child: EmptyState(compact: true, emoji: emoji, title: title));

    final Widget content = switch (_tab) {
      0 => posts.isEmpty
          ? empty('📝', 'এখনো কোনো পোস্ট নেই')
          : SliverList.builder(
              itemCount: posts.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: PostCard(key: ValueKey(posts[i].id), post: posts[i]),
              ),
            ),
      1 => photos.isEmpty
          ? empty('🖼️', 'এখনো কোনো ছবি নেই')
          : SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, mainAxisSpacing: 6, crossAxisSpacing: 6),
                itemCount: photos.length,
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => context.push('/post/${photos[i].id}'),
                  child: AppImage(photos[i].image,
                      borderRadius: BorderRadius.circular(Radii.lg),
                      fallbackEmoji: '🖼️'),
                ),
              ),
            ),
      2 => products.isEmpty
          ? empty('📦', 'এখন কিছু বিক্রি নেই')
          : SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverGrid.builder(
                gridDelegate: productGridDelegate(context),
                itemCount: products.length,
                itemBuilder: (_, i) => ProductCard(product: products[i]),
              ),
            ),
      _ => reviews.isEmpty
          ? empty('⭐', 'এখনো কোনো লেখা রিভিউ নেই')
          : SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList.separated(
                itemCount: reviews.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final r = reviews[i];
                  return SurfaceCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                                child:
                                    Text(r.reviewerName, style: t.titleSmall)),
                            RatingStars(rating: r.rating),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(r.comment, style: t.bodyMedium),
                        Text(Bn.relative(r.createdAt), style: t.bodySmall),
                      ],
                    ),
                  );
                },
              ),
            ),
    };

    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
              child: ColoredBox(color: AppColors.surface, child: header)),
          content,
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton(
      {required this.label, required this.onPressed, this.filled = true});
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) => FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: const StadiumBorder(),
          backgroundColor:
              filled ? AppColors.primary : AppColors.primaryLight,
          foregroundColor: filled ? Colors.white : AppColors.primaryDark,
        ),
        onPressed: onPressed,
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(value, style: t.titleLarge),
          Text(label, style: t.bodySmall),
        ],
      ),
    );
  }
}
