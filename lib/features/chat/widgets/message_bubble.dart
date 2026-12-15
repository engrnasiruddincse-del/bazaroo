import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/voice_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/category_visuals.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/photo_viewer.dart';
import '../../../data/models/chat.dart';
import '../../products/products_controller.dart';
import 'chat_composer.dart';

class MessageBubble extends ConsumerWidget {
  const MessageBubble({super.key, required this.message});
  final ChatMessage message;

  Future<void> _openMap(BuildContext context) async {
    var ok = false;
    try {
      ok = await launchUrl(
          Uri.https('www.google.com', '/maps/search/',
              {'api': '1', 'query': message.text}),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && context.mounted) {
      showAppSnack(context, 'ম্যাপ খোলা যায়নি', kind: SnackKind.error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = message;
    final t = Theme.of(context).textTheme;
    final mine = m.senderId == AppConstants.currentUserId;

    final Widget body = switch (m.type) {
      MessageType.text => Text(m.text,
          style: const TextStyle(
              color: AppColors.text, fontSize: 15.5, height: 1.45)),
      MessageType.voice => _Voice(message: m),
      MessageType.image => GestureDetector(
          onTap: () => showPhoto(context, m.mediaPath),
          child: AppImage(m.mediaPath,
              width: 230,
              height: 230,
              borderRadius: BorderRadius.circular(14),
              fallbackEmoji: '🖼️'),
        ),
      MessageType.product => _Product(productId: m.productId),
      MessageType.offer || MessageType.deal => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              backgroundColor: m.type == MessageType.deal
                  ? AppColors.primary
                  : AppColors.secondary,
              foregroundColor: Colors.white,
              child: Icon(m.type == MessageType.deal
                  ? Icons.handshake_rounded
                  : Icons.sell_rounded),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.type == MessageType.deal ? 'ডিল ফাইনাল' : 'দামের অফার',
                      style: t.bodySmall),
                  Text(Bn.currency(m.amount ?? 0), style: t.titleLarge),
                ],
              ),
            ),
          ],
        ),
      MessageType.location => InkWell(
          onTap: () => _openMap(context),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on_rounded,
                  color: AppColors.error, size: 32),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.text, style: t.titleSmall),
                    const Text('ম্যাপে দেখুন',
                        style:
                            TextStyle(color: AppColors.primary, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
    };

    final flush = m.type == MessageType.image || m.type == MessageType.product;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: flush
            ? const EdgeInsets.fromLTRB(4, 4, 4, 6)
            : const EdgeInsets.fromLTRB(14, 10, 12, 6),
        decoration: BoxDecoration(
          color: mine ? const Color(0xFFD5F2E2) : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          boxShadow: mine ? null : AppShadows.soft,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            body,
            const SizedBox(height: 2),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: flush ? 8 : 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(Bn.time(m.sentAt),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted)),
                  if (mine) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.done_rounded,
                        size: 14, color: AppColors.textMuted),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Voice extends ConsumerWidget {
  const _Voice({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(voicePlayerProvider);
    final active = playback.path == message.mediaPath;
    final playing = active && playback.playing;
    final total = message.seconds < 1 ? 1 : message.seconds;
    return SizedBox(
      width: 220,
      child: Row(
        children: [
          IconButton.filled(
            tooltip: playing ? 'থামান' : 'ভয়েস শুনুন',
            onPressed: () async {
              try {
                await ref
                    .read(voicePlayerProvider.notifier)
                    .toggle(message.mediaPath);
              } catch (e) {
                if (context.mounted) {
                  showAppSnack(context, ErrorMapper.toBangla(e),
                      kind: SnackKind.error);
                }
              }
            },
            icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: WaveBars(
              levels: message.wave,
              progress: active
                  ? (playback.position.inMilliseconds / (total * 1000))
                      .clamp(0.0, 1.0)
                  : 0,
            ),
          ),
          const SizedBox(width: 8),
          Text(
              voiceTime(active ? playback.position.inSeconds : message.seconds),
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _Product extends ConsumerWidget {
  const _Product({required this.productId});
  final String? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p =
        productId == null ? null : ref.watch(productByIdProvider(productId!));
    if (p == null) {
      return const Padding(
          padding: EdgeInsets.all(10),
          child: Text('পণ্যটি আর পাওয়া যাচ্ছে না'));
    }
    return InkWell(
      onTap: () => context.push('/product/${p.id}'),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppImage(p.primaryImage,
                width: 56,
                height: 56,
                borderRadius: BorderRadius.circular(Radii.md),
                fallbackEmoji: emojiFor(p.categoryId)),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall),
                  Text('${Bn.currency(p.price)} / ${p.unit}',
                      style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
