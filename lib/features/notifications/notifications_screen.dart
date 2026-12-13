import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/states.dart';
import '../../data/models/app_notification.dart';
import 'notifications_controller.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationsControllerProvider);
    final unread = ref.watch(unreadNotificationCountProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('নোটিফিকেশন'),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () => ref
                  .read(notificationsControllerProvider.notifier)
                  .markAllRead(),
              child: const Text('সব পড়া হয়েছে'),
            ),
        ],
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(notificationsControllerProvider)),
        data: (list) => list.isEmpty
            ? const EmptyState(
                emoji: '🔔',
                title: 'কোনো নোটিফিকেশন নেই',
                message: 'অর্ডার, বার্তা ও পণ্যের খবর এখানে দেখাবে।',
              )
            : RefreshIndicator(
                onRefresh: () async =>
                    ref.invalidate(notificationsControllerProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: list.length,
                  separatorBuilder: (_, _) =>
                      const Divider(indent: 76, height: 1),
                  itemBuilder: (_, i) => _Tile(n: list[i]),
                ),
              ),
      ),
    );
  }
}

class _Tile extends ConsumerWidget {
  const _Tile({required this.n});
  final AppNotification n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (icon, color) = switch (n.type) {
      NotificationType.order => (Icons.receipt_long_rounded, AppColors.info),
      NotificationType.product => (Icons.storefront_rounded, AppColors.primary),
      NotificationType.message =>
        (Icons.chat_bubble_rounded, const Color(0xFF7C3AED)),
      NotificationType.interest =>
        (Icons.favorite_rounded, AppColors.secondaryDark),
      NotificationType.system => (Icons.campaign_rounded, AppColors.textMuted),
    };
    final t = Theme.of(context).textTheme;
    return Material(
      color: n.isRead ? Colors.transparent : AppColors.primaryLight.withValues(alpha: 0.5),
      child: InkWell(
        onTap: () {
          ref.read(notificationsControllerProvider.notifier).markRead(n.id);
          if (n.route != null) context.push(n.route!);
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(n.title,
                              style: t.titleSmall?.copyWith(
                                  fontWeight: n.isRead
                                      ? FontWeight.w600
                                      : FontWeight.w700)),
                        ),
                        if (!n.isRead)
                          Container(
                            width: 9,
                            height: 9,
                            decoration: const BoxDecoration(
                                color: AppColors.secondary,
                                shape: BoxShape.circle),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(n.body, style: t.bodyMedium),
                    const SizedBox(height: 4),
                    Text(Bn.relative(n.createdAt), style: t.bodySmall),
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
