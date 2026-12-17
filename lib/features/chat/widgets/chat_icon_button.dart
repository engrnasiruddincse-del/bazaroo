import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/bn_format.dart';
import '../../authentication/require_login.dart';
import '../chat_controller.dart';

/// App-bar shortcut to all chats, with the unread count.
class ChatIconButton extends ConsumerWidget {
  const ChatIconButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadChatCountProvider);
    return IconButton(
      tooltip: 'মেসেজ',
      onPressed: () => context.push('/chats'),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(Bn.digits(unread)),
        child: const Icon(Icons.chat_bubble_outline_rounded),
      ),
    );
  }
}

/// Opens (or starts) the conversation with a person.
Future<void> openChatWith(
  BuildContext context,
  WidgetRef ref, {
  required String userId,
  required String name,
  required String avatar,
}) async {
  if (!requireLogin(context, ref)) return;
  final conv = await ref
      .read(chatControllerProvider.notifier)
      .start(otherUserId: userId, otherName: name, otherAvatar: avatar);
  if (context.mounted) context.push('/chat/${conv.id}');
}
