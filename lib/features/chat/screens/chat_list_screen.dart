import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/chat.dart';
import '../chat_controller.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(chatControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('বার্তা')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorState(
            error: e, onRetry: () => ref.invalidate(chatControllerProvider)),
        data: (list) {
          final sorted = [...list]
            ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
          if (sorted.isEmpty) {
            return EmptyState(
              emoji: '💬',
              title: 'এখনো কোনো বার্তা নেই',
              message: 'পণ্যের পাতায় "বার্তা" চাপ দিয়ে বিক্রেতার সাথে কথা বলুন।',
              actions: [
                FilledButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('পণ্য দেখুন'),
                ),
              ],
            );
          }
          return ListView.separated(
            itemCount: sorted.length,
            separatorBuilder: (_, _) => const Divider(indent: 80, height: 1),
            itemBuilder: (_, i) => _ConversationTile(c: sorted[i]),
          );
        },
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.c});
  final Conversation c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final last = c.lastMessage;
    final mine = last?.senderId == AppConstants.currentUserId;
    final preview = last == null
        ? 'কথোপকথন শুরু করুন'
        : last.type == MessageType.product
            ? '📦 একটি পণ্য শেয়ার করা হয়েছে'
            : '${mine ? 'আপনি: ' : ''}${last.text}';
    final unread = c.unreadCount > 0;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      onTap: () => context.push('/chat/${c.id}'),
      leading: AppAvatar(url: c.otherAvatar, size: 52, name: c.otherName),
      title: Text(c.otherName,
          style: t.titleSmall
              ?.copyWith(fontWeight: unread ? FontWeight.w700 : FontWeight.w600)),
      subtitle: Text(
        preview,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: t.bodyMedium?.copyWith(
          color: unread ? AppColors.text : AppColors.textMuted,
          fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (last != null) Text(Bn.relative(last.sentAt), style: t.bodySmall),
          const SizedBox(height: 4),
          if (unread)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(Bn.digits(c.unreadCount),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}
