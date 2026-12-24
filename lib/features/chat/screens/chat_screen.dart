import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/voice_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/category_visuals.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/chat.dart';
import '../../location/location_controller.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../../products/products_controller.dart';
import '../../products/widgets/product_actions.dart';
import '../chat_controller.dart';
import '../widgets/chat_composer.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});
  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  late final ChatController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(chatControllerProvider.notifier);
    _controller.openConversationId = widget.conversationId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.markRead(widget.conversationId);
    });
  }

  @override
  void dispose() {
    if (_controller.openConversationId == widget.conversationId) {
      _controller.openConversationId = null;
    }
    super.dispose();
  }

  Future<void> _price(Conversation conv, MessageType type) async {
    final productId = conv.currentProductId;
    final product = productId == null
        ? null
        : ref.read(productByIdProvider(productId));
    final lastOffer = conv.messages
        .where((m) => m.type == MessageType.offer)
        .lastOrNull
        ?.amount;
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => _PriceDialog(
        title: type == MessageType.deal ? 'ডিল ফাইনাল করুন' : 'দামের অফার দিন',
        unit: product?.unit,
        initial: type == MessageType.deal ? lastOffer ?? product?.price : null,
      ),
    );
    if (amount == null || !mounted) return;
    await _controller.send(
      widget.conversationId,
      '',
      type: type,
      amount: amount,
    );
  }

  Future<void> _location() async {
    final loc = ref.read(locationControllerProvider).location;
    if (loc == null) {
      showAppSnack(context, 'আগে আপনার এলাকা নির্বাচন করুন');
      await showLocationPicker(context);
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: 'এলাকা পাঠাবেন?',
      message: '${loc.fullLabel}\n\nশুধু এলাকার নাম যাবে, সঠিক অবস্থান নয়।',
      confirmLabel: 'পাঠান',
      icon: Icons.location_on_rounded,
    );
    if (!ok || !mounted) return;
    await _controller.send(
      widget.conversationId,
      loc.fullLabel,
      type: MessageType.location,
    );
  }

  Future<void> _block(Conversation conv, bool block) async {
    if (block) {
      final ok = await showConfirmDialog(
        context,
        title: '${conv.otherName}-কে ব্লক করবেন?',
        message: 'তাঁর নতুন মেসেজ আর আসবে না। পরে চাইলে ব্লক তুলে নিতে পারবেন।',
        confirmLabel: 'ব্লক করুন',
        destructive: true,
        icon: Icons.block_rounded,
      );
      if (!ok) return;
    }
    await ref
        .read(blockedPeopleProvider.notifier)
        .set(conv.otherUserId, blocked: block);
  }

  @override
  Widget build(BuildContext context) {
    // Holding the player here stops playback when the chat closes.
    ref.listen(voicePlayerProvider, (_, _) {});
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
    final t = Theme.of(context).textTheme;
    final blocked = ref.watch(blockedPeopleProvider).contains(conv.otherUserId);
    final messages = conv.messages.reversed.toList();
    final person = ref.watch(sellerByIdProvider(conv.otherUserId));
    final productId = conv.currentProductId;
    final product = productId == null
        ? null
        : ref.watch(productByIdProvider(productId));

    return Scaffold(
      backgroundColor: const Color(0xFFEFF6F2),
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: person == null
              ? null
              : () => context.push('/seller/${conv.otherUserId}'),
          child: Row(
            children: [
              AppAvatar(url: conv.otherAvatar, size: 42, name: conv.otherName),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conv.otherName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleMedium,
                    ),
                    if (person != null)
                      Text(
                        person.locationLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (person != null)
            IconButton(
              tooltip: 'কল করুন',
              onPressed: () => openDialer(context, person.name, person.phone),
              icon: const Icon(Icons.call_outlined, color: AppColors.primary),
            ),
          PopupMenuButton<String>(
            tooltip: 'আরও',
            onSelected: (v) => v == 'report'
                ? showReportSheet(
                    context,
                    title: 'রিপোর্ট করুন',
                    name: conv.otherName,
                    reasons: AppConstants.personReportReasons,
                    targetType: 'person',
                    targetId: conv.otherUserId,
                  )
                : _block(conv, !blocked),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'report', child: Text('রিপোর্ট করুন')),
              PopupMenuItem(
                value: 'block',
                child: Text(blocked ? 'ব্লক তুলে নিন' : 'ব্লক করুন'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (product != null)
            Material(
              color: AppColors.surface,
              child: InkWell(
                onTap: () => context.push('/product/${product.id}'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 12, 10),
                  child: Row(
                    children: [
                      AppImage(
                        product.primaryImage,
                        width: 46,
                        height: 46,
                        borderRadius: BorderRadius.circular(Radii.md),
                        fallbackEmoji: emojiFor(product.categoryId),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.titleSmall,
                            ),
                            Text(
                              '${Bn.currency(product.price)} / ${product.unit}',
                              style: t.titleSmall?.copyWith(
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSubtle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(12),
              itemCount: messages.length + 1,
              itemBuilder: (_, i) {
                if (i == messages.length) return const _SafetyNote();
                final m = messages[i];
                final older = i + 1 < messages.length ? messages[i + 1] : null;
                final showDate =
                    older == null ||
                    !DateUtils.isSameDay(older.sentAt, m.sentAt);
                return Column(
                  children: [
                    if (showDate) _DateChip(date: m.sentAt),
                    MessageBubble(message: m),
                  ],
                );
              },
            ),
          ),
          if (blocked)
            Container(
              color: AppColors.surface,
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    const Text('আপনি এই ব্যক্তিকে ব্লক করেছেন'),
                    TextButton(
                      onPressed: () => _block(conv, false),
                      child: const Text('ব্লক তুলে নিন'),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              color: AppColors.surface,
              child: Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
                    child: Row(
                      children: [
                        for (final (icon, label, action) in [
                          (
                            Icons.sell_outlined,
                            'অফার করুন',
                            () => _price(conv, MessageType.offer),
                          ),
                          (
                            Icons.handshake_outlined,
                            'ডিল ফাইনাল',
                            () => _price(conv, MessageType.deal),
                          ),
                          (Icons.location_on_outlined, 'লোকেশন', _location),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ActionChip(
                              avatar: Icon(
                                icon,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              label: Text(label),
                              onPressed: action,
                            ),
                          ),
                        if (product != null && messages.length < 3)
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
                  ChatComposer(conversationId: widget.conversationId),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SafetyNote extends StatelessWidget {
  const _SafetyNote();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.secondaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shield_outlined, size: 18, color: Color(0xFF7A4A00)),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'পণ্য হাতে না পেয়ে অগ্রিম টাকা পাঠাবেন না।',
              style: TextStyle(fontSize: 13, color: Color(0xFF7A4A00)),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      DateUtils.isSameDay(date, DateTime.now()) ? 'আজ' : Bn.date(date),
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

class _PriceDialog extends StatefulWidget {
  const _PriceDialog({required this.title, this.unit, this.initial});
  final String title;
  final String? unit;
  final double? initial;

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  late final _amount = TextEditingController(
    text: widget.initial == null
        ? ''
        : Bn.number(widget.initial!).replaceAll(',', ''),
  );
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final v = Bn.parseNumber(_amount.text);
    if (v == null || !v.isFinite || v <= 0) {
      setState(() => _error = 'সঠিক দাম লিখুন');
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _amount,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        prefixText: '৳ ',
        labelText: widget.unit == null ? 'দাম' : 'দাম (প্রতি ${widget.unit})',
        errorText: _error,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('বাতিল'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(96, 46)),
        onPressed: _submit,
        child: const Text('পাঠান'),
      ),
    ],
  );
}
