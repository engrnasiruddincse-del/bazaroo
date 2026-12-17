import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/speech_input.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/segmented_tabs.dart';
import '../../core/widgets/states.dart';
import '../../core/widgets/voice_input.dart';
import '../../data/models/post.dart';
import '../authentication/auth_controller.dart';
import '../authentication/require_login.dart';
import '../chat/widgets/chat_icon_button.dart';
import '../location/location_controller.dart';
import '../notifications/notifications_controller.dart';
import '../products/products_controller.dart';
import 'community_controller.dart';
import 'post_card.dart';

/// The "পোস্ট" tab: the community feed. With [topic] it opens as its own
/// page showing only that kind of post.
class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key, this.topic, this.title = 'পোস্ট'});
  final PostType? topic;
  final String title;

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  int _tab = 0; // 0 all, 1 my area, 2 following
  late PostType? _topic = widget.topic;
  final _search = TextEditingController();
  bool _searching = false;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final posts = ref.watch(communityControllerProvider);
    final follows = ref.watch(followsControllerProvider);
    final district = ref.watch(locationControllerProvider).location?.district;
    final unread = ref.watch(unreadNotificationCountProvider);
    final t = Theme.of(context).textTheme;
    final q = _query.trim().toLowerCase();

    bool matches(Post p) =>
        switch (_tab) {
          1 => district != null && p.district == district,
          2 => follows.contains(p.authorId),
          _ => true,
        } &&
        (_topic == null || p.type == _topic) &&
        (q.isEmpty ||
            p.text.toLowerCase().contains(q) ||
            p.authorName.toLowerCase().contains(q));

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _search,
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                    hintText: 'পোস্ট বা মানুষ খুঁজুন',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none),
              )
            : Text(widget.title,
                style: (widget.topic == null ? t.headlineMedium : t.titleLarge)
                    ?.copyWith(color: AppColors.primary)),
        actions: [
          if (_searching)
            VoiceInputButton(
              onText: (text) => setState(() {
                _query = spokenQuery(text);
                _search.text = _query;
              }),
            ),
          IconButton(
            tooltip: _searching ? 'খোঁজা বন্ধ করুন' : 'খুঁজুন',
            onPressed: () => setState(() {
              _searching = !_searching;
              _query = '';
              _search.clear();
            }),
            icon: Icon(
                _searching ? Icons.close_rounded : Icons.search_rounded),
          ),
          const ChatIconButton(),
          IconButton(
            tooltip: 'নোটিফিকেশন',
            onPressed: () => context.push('/notifications'),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text(Bn.digits(unread)),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: posts.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(communityControllerProvider)),
        data: (all) {
          final list = all.where(matches).toList();
          return RefreshIndicator(
            onRefresh: () => ref.refresh(communityControllerProvider.future),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Container(
                  color: AppColors.surface,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: SegmentedTabs(
                    labels: const ['সব', 'আমার এলাকা', 'ফলো করছি'],
                    index: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                ),
                Container(
                  color: AppColors.surface,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                    child: Row(
                      children: [
                        for (final type in [null, ...PostType.values])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: Text(type?.label ?? 'সব বিষয়'),
                              selected: _topic == type,
                              onSelected: (_) => setState(() => _topic = type),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (q.isEmpty) _Composer(topic: widget.topic),
                for (final (i, p) in list.indexed) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: PostCard(key: ValueKey(p.id), post: p),
                  ),
                  if (i == 1 && _tab == 0 && _topic == null && q.isEmpty)
                    const _PeopleStrip(),
                ],
                if (list.isEmpty)
                  EmptyState(
                    emoji: '💬',
                    title: q.isEmpty
                        ? 'এখানে এখনো কোনো পোস্ট নেই'
                        : 'কিছু পাওয়া যায়নি',
                    message: q.isNotEmpty
                        ? 'অন্য শব্দ দিয়ে খুঁজে দেখুন।'
                        : switch (_tab) {
                            2 => 'কাউকে ফলো করলে তার পোস্ট এখানে দেখাবে।',
                            1 when district == null =>
                              'হোম পাতা থেকে আপনার এলাকা নির্বাচন করুন।',
                            _ => 'প্রথম পোস্টটি আপনিই করুন।',
                          },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// "কী ভাবছেন?" box with shortcuts into the post screen.
class _Composer extends ConsumerWidget {
  const _Composer({this.topic});
  final PostType? topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    final t = Theme.of(context).textTheme;
    return Container(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () =>
                    context.push('/seller/${AppConstants.currentUserId}'),
                child: AppAvatar(
                    url: user?.avatarUrl, name: user?.name, size: 46),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Material(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(26),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(26),
                    onTap: () => context.push(
                        topic == null
                            ? '/new-post'
                            : '/new-post?type=${topic!.name}'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 13),
                      child: Text('কী ভাবছেন?',
                          style: t.bodyLarge
                              ?.copyWith(color: AppColors.textMuted)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final (icon, label, color, query) in const [
                (Icons.photo_library_rounded, 'ছবি', AppColors.success,
                    'photo=1'),
                (Icons.help_rounded, 'প্রশ্ন', AppColors.info,
                    'type=question'),
                (Icons.campaign_rounded, 'লাগবে', AppColors.secondaryDark,
                    'type=need'),
              ])
                Expanded(
                  child: InkWell(
                    onTap: () => context.push('/new-post?$query'),
                    child: SizedBox(
                      height: 46,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            Icon(icon, color: color, size: 22),
                            const SizedBox(width: 6),
                            Text(label, style: t.titleSmall),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// People the user does not follow yet.
class _PeopleStrip extends ConsumerWidget {
  const _PeopleStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final follows = ref.watch(followsControllerProvider);
    final people = (ref.watch(sellersProvider).asData?.value ?? const [])
        .where((s) =>
            s.id != AppConstants.currentUserId && !follows.contains(s.id))
        .take(8)
        .toList();
    if (people.isEmpty) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('যাদের ফলো করতে পারেন', style: t.titleLarge),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 16, right: 6),
            child: Row(
              children: [
                for (final s in people)
                  Container(
                    width: 158,
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(Radii.lg),
                    ),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () => context.push('/seller/${s.id}'),
                          child: Column(
                            children: [
                              AppAvatar(
                                  url: s.avatarUrl, name: s.name, size: 68),
                              const SizedBox(height: 8),
                              Text(s.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.titleSmall),
                              Text(s.businessType,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodySmall),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.tonal(
                          style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryLight,
                              foregroundColor: AppColors.primaryDark,
                              minimumSize: const Size.fromHeight(44)),
                          onPressed: () {
                            if (!requireLogin(context, ref)) return;
                            ref
                                .read(followsControllerProvider.notifier)
                                .toggle(s.id);
                          },
                          child: const Text('ফলো করুন'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One post with its comments.
class PostScreen extends ConsumerStatefulWidget {
  const PostScreen({super.key, required this.postId});
  final String postId;

  @override
  ConsumerState<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends ConsumerState<PostScreen> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send(Post post) {
    if (_text.text.trim().isEmpty || !requireLogin(context, ref)) return;
    ref.read(communityControllerProvider.notifier).comment(post, _text.text);
    _text.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final post = ref.watch(postByIdProvider(widget.postId));
    final user = ref.watch(authControllerProvider);
    final t = Theme.of(context).textTheme;
    if (post == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('পোস্ট')),
        body: ref.watch(communityControllerProvider).isLoading
            ? const LoadingView()
            : const EmptyState(emoji: '💬', title: 'পোস্টটি পাওয়া যায়নি'),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('পোস্ট')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                PostCard(post: post, full: true),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Text('মন্তব্য', style: t.titleMedium),
                ),
                if (post.comments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text('এখনো কোনো মন্তব্য নেই।', style: t.bodySmall),
                  ),
                for (final c in post.comments) _Comment(comment: c),
              ],
            ),
          ),
          const Divider(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              child: Row(
                children: [
                  AppAvatar(url: user?.avatarUrl, name: user?.name, size: 38),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'মন্তব্য লিখুন...',
                        fillColor: AppColors.surfaceMuted,
                        border: _round,
                        enabledBorder: _round,
                        focusedBorder: _round,
                      ),
                    ),
                  ),
                  VoiceInputButton(
                    tooltip: 'বলে লিখুন',
                    dictation: true,
                    onText: (text) => appendSpoken(_text, text),
                  ),
                  IconButton(
                    tooltip: 'পাঠান',
                    onPressed: () => _send(post),
                    icon: const Icon(Icons.send_rounded,
                        color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static final _round = OutlineInputBorder(
      borderRadius: BorderRadius.circular(26), borderSide: BorderSide.none);
}

class _Comment extends StatelessWidget {
  const _Comment({required this.comment});
  final PostComment comment;

  @override
  Widget build(BuildContext context) {
    final c = comment;
    final t = Theme.of(context).textTheme;
    final open =
        c.authorId == null ? null : () => context.push('/seller/${c.authorId}');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: open,
            child:
                AppAvatar(url: c.authorAvatar, name: c.authorName, size: 38),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                          onTap: open,
                          child: Text(c.authorName, style: t.titleSmall)),
                      Text(c.text, style: t.bodyMedium),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 14, top: 2),
                  child: Text(Bn.relative(c.createdAt), style: t.bodySmall),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
