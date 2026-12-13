import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/category_visuals.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/chat.dart';
import '../../products/products_controller.dart';
import '../chat_controller.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});
  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  late final ChatController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(chatControllerProvider.notifier);
    _controller.openConversationId = widget.conversationId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.markRead(widget.conversationId);
    });
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    if (_controller.openConversationId == widget.conversationId) {
      _controller.openConversationId = null;
    }
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _controller.send(widget.conversationId, text);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(chatControllerProvider);
    final conv = async.asData?.value
        .where((c) => c.id == widget.conversationId)
        .firstOrNull;
    if (async.isLoading && conv == null) {
      return const Scaffold(body: LoadingView());
    }
    if (conv == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(emoji: '💬', title: 'কথোপকথনটি পাওয়া যায়নি'),
      );
    }
    final messages = conv.messages.reversed.toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: conv.otherUserId.startsWith('s')
              ? () => context.push('/seller/${conv.otherUserId}')
              : null,
          child: Row(
            children: [
              AppAvatar(url: conv.otherAvatar, size: 38, name: conv.otherName),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(conv.otherName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text('সাধারণত দ্রুত উত্তর দেন',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.secondaryLight,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: const Text(
              'নিরাপত্তা: পণ্য হাতে না পেয়ে অগ্রিম টাকা পাঠাবেন না।',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF7A4A00)),
            ),
          ),
          Expanded(
            child: messages.isEmpty
                ? const EmptyState(
                    emoji: '👋',
                    title: 'কথোপকথন শুরু করুন',
                    message: 'পণ্য, দাম বা ডেলিভারি নিয়ে প্রশ্ন করুন।',
                  )
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    itemCount: messages.length,
                    itemBuilder: (_, i) {
                      final m = messages[i];
                      final older = i + 1 < messages.length ? messages[i + 1] : null;
                      final showDate = older == null ||
                          older.sentAt.day != m.sentAt.day ||
                          older.sentAt.month != m.sentAt.month;
                      return Column(
                        children: [
                          if (showDate) _DateChip(date: m.sentAt),
                          _Bubble(message: m),
                        ],
                      );
                    },
                  ),
          ),
          if (messages.isEmpty || messages.length < 3)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final q in const [
                    'পণ্যটি কি এখনো আছে?',
                    'দাম কিছু কমানো যাবে?',
                    'ডেলিভারি কবে পাব?',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(q),
                        onPressed: () =>
                            _controller.send(widget.conversationId, q),
                      ),
                    ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'বার্তা লিখুন...',
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.primary),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: 'পাঠান',
                    onPressed: _input.text.trim().isEmpty ? null : _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(Bn.date(date), style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}

class _Bubble extends ConsumerWidget {
  const _Bubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = message.senderId == AppConstants.currentUserId;
    final maxW = MediaQuery.sizeOf(context).width * 0.75;
    Widget content;
    if (message.type == MessageType.product && message.productId != null) {
      final p = ref.watch(productByIdProvider(message.productId!));
      content = InkWell(
        onTap: p == null ? null : () => context.push('/product/${p.id}'),
        child: Container(
          width: 230,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: p == null
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('পণ্যটি আর পাওয়া যাচ্ছে না'),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 16 / 9,
                      child: AppImage(p.primaryImage,
                          fallbackEmoji: emojiFor(p.categoryId)),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall),
                          Text('${Bn.currency(p.price)} / ${p.unit}',
                              style: const TextStyle(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          const Text('পণ্যটি দেখুন →',
                              style: TextStyle(
                                  color: AppColors.primary, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      );
    } else {
      content = Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          boxShadow: mine ? null : AppShadows.soft,
        ),
        child: Text(
          message.text,
          style: TextStyle(
              color: mine ? Colors.white : AppColors.text, fontSize: 15, height: 1.4),
        ),
      );
    }
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Column(
            crossAxisAlignment:
                mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              content,
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(Bn.time(message.sentAt),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSubtle)),
                  if (mine) ...[
                    const SizedBox(width: 3),
                    const Icon(Icons.done_all_rounded,
                        size: 14, color: AppColors.primary),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
