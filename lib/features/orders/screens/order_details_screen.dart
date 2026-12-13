import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/order.dart';
import '../../chat/chat_controller.dart';
import '../../products/products_controller.dart';
import '../../products/widgets/product_actions.dart';
import '../orders_controller.dart';

class OrderDetailsScreen extends ConsumerStatefulWidget {
  const OrderDetailsScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends ConsumerState<OrderDetailsScreen> {
  bool _busy = false;

  Future<void> _setStatus(Order o, OrderStatus status, {bool confirm = false}) async {
    if (confirm) {
      final ok = await showConfirmDialog(
        context,
        title: 'অর্ডার বাতিল করবেন?',
        message: 'অর্ডার ${Bn.digits(o.code)} বাতিল করা হলে আর ফিরিয়ে আনা যাবে না।',
        confirmLabel: 'হ্যাঁ, বাতিল করুন',
        cancelLabel: 'না, রাখুন',
        destructive: true,
        icon: Icons.cancel_outlined,
      );
      if (!ok) return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(ordersControllerProvider.notifier).updateStatus(o.id, status);
      if (mounted) {
        showAppSnack(context, 'অর্ডারের অবস্থা: ${status.label}',
            kind: status == OrderStatus.cancelled
                ? SnackKind.info
                : SnackKind.success);
      }
    } catch (e) {
      if (mounted) showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(ordersControllerProvider);
    final order = ref.watch(orderByIdProvider(widget.orderId));
    if (async.isLoading && order == null) {
      return const Scaffold(body: LoadingView());
    }
    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(emoji: '📭', title: 'অর্ডারটি পাওয়া যায়নি'),
      );
    }
    final asSeller = order.sellerId == AppConstants.currentUserId;
    final t = Theme.of(context).textTheme;
    final seller = ref.watch(sellerByIdProvider(order.sellerId));

    return Scaffold(
      appBar: AppBar(title: Text('অর্ডার ${Bn.digits(order.code)}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SurfaceCard(
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: order.status.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(order.status.icon, color: order.status.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.status.label,
                          style: t.titleMedium?.copyWith(color: order.status.color)),
                      Text('অর্ডারের সময়: ${Bn.dateTime(order.createdAt)}',
                          style: t.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('অর্ডারের অবস্থা', style: t.titleMedium),
                const SizedBox(height: 12),
                OrderTimeline(order: order),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SurfaceCard(
            onTap: () => context.push('/product/${order.productId}'),
            child: Row(
              children: [
                AppImage(order.productImage,
                    width: 72,
                    height: 72,
                    borderRadius: BorderRadius.circular(Radii.md)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.productName, style: t.titleSmall),
                      Text(
                          '${Bn.number(order.quantity)} ${order.unit} × ${Bn.currency(order.unitPrice)}',
                          style: t.bodyMedium),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('মূল্য বিবরণ', style: t.titleMedium),
                const SizedBox(height: 8),
                _Row('পণ্যের দাম', Bn.currency(order.subtotal)),
                _Row('ডেলিভারি চার্জ', Bn.currency(order.deliveryFee)),
                const Divider(height: 18),
                _Row('মোট', Bn.currency(order.total), bold: true),
                _Row('পেমেন্ট পদ্ধতি', order.paymentMethod),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(asSeller ? 'ক্রেতার তথ্য' : 'বিক্রেতা ও ডেলিভারি',
                    style: t.titleMedium),
                const SizedBox(height: 8),
                _Row(asSeller ? 'ক্রেতা' : 'বিক্রেতা',
                    asSeller ? order.buyerName : order.sellerName),
                _Row('ডেলিভারি ঠিকানা', order.deliveryAddress),
                if (order.note.isNotEmpty) _Row('নোট', order.note),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                        onPressed: () {
                          final phone = asSeller
                              ? order.buyerPhone
                              : (seller?.phone ?? '');
                          if (phone.isEmpty) {
                            showAppSnack(context, 'ফোন নম্বর পাওয়া যায়নি',
                                kind: SnackKind.error);
                            return;
                          }
                          confirmAndCall(context,
                              asSeller ? order.buyerName : order.sellerName, phone);
                        },
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: const Text('কল করুন'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                        onPressed: () async {
                          final conv = await ref
                              .read(chatControllerProvider.notifier)
                              .start(
                                otherUserId:
                                    asSeller ? order.buyerId : order.sellerId,
                                otherName:
                                    asSeller ? order.buyerName : order.sellerName,
                                otherAvatar: asSeller ? '' : (seller?.avatarUrl ?? ''),
                              );
                          if (context.mounted) context.push('/chat/${conv.id}');
                        },
                        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                        label: const Text('বার্তা'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 90),
        ],
      ),
      bottomNavigationBar: _actions(order, asSeller),
    );
  }

  Widget? _actions(Order o, bool asSeller) {
    final buttons = <Widget>[];
    if (asSeller && o.status.isOpen) {
      final next = o.status.next;
      buttons.add(
        PopupMenuButton<OrderStatus>(
          tooltip: 'অবস্থা পরিবর্তন',
          onSelected: (s) =>
              _setStatus(o, s, confirm: s == OrderStatus.cancelled),
          itemBuilder: (_) => [
            for (final s in OrderStatus.values)
              if (s != o.status && s != OrderStatus.pending)
                PopupMenuItem(
                  value: s,
                  child: Row(children: [
                    Icon(s.icon, color: s.color, size: 18),
                    const SizedBox(width: 8),
                    Text(s.label),
                  ]),
                ),
          ],
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primary),
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            child: const Row(children: [
              Icon(Icons.more_horiz_rounded, color: AppColors.primary),
              SizedBox(width: 4),
              Text('অবস্থা', style: TextStyle(color: AppColors.primary,
                  fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );
      if (next != null) {
        buttons.add(const SizedBox(width: 10));
        buttons.add(Expanded(
          child: AppButton(
            label: next == OrderStatus.confirmed
                ? 'অর্ডার নিশ্চিত করুন'
                : '"${next.label}" করুন',
            icon: next.icon,
            loading: _busy,
            onPressed: () => _setStatus(o, next),
          ),
        ));
      }
    } else if (!asSeller && o.status.buyerCanCancel) {
      buttons.add(Expanded(
        child: AppButton(
          label: 'অর্ডার বাতিল করুন',
          icon: Icons.cancel_outlined,
          color: AppColors.error,
          loading: _busy,
          onPressed: () => _setStatus(o, OrderStatus.cancelled, confirm: true),
        ),
      ));
    }
    if (buttons.isEmpty) return null;
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: SafeArea(top: false, child: Row(children: buttons)),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: t.bodyMedium?.copyWith(color: AppColors.textMuted)),
          ),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.right,
                style: bold ? t.titleMedium : t.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// Vertical status timeline.
class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cancelled = order.status == OrderStatus.cancelled;
    final steps = cancelled
        ? order.history.map((e) => e.status).toList()
        : orderFlow;
    final reachedIndex = cancelled
        ? steps.length - 1
        : orderFlow.indexOf(order.status);

    DateTime? timeOf(OrderStatus s) {
      for (final e in order.history.reversed) {
        if (e.status == s) return e.at;
      }
      return null;
    }

    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i <= reachedIndex
                              ? steps[i].color
                              : AppColors.surfaceMuted,
                          border: i == reachedIndex
                              ? Border.all(
                                  color: steps[i].color.withValues(alpha: 0.3),
                                  width: 4,
                                  strokeAlign: BorderSide.strokeAlignOutside)
                              : null,
                        ),
                        child: Icon(
                          i < reachedIndex ? Icons.check_rounded : steps[i].icon,
                          size: 14,
                          color: i <= reachedIndex
                              ? Colors.white
                              : AppColors.textSubtle,
                        ),
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            color: i < reachedIndex
                                ? steps[i].color
                                : AppColors.border,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          steps[i].label,
                          style: t.titleSmall?.copyWith(
                            color: i <= reachedIndex
                                ? AppColors.text
                                : AppColors.textSubtle,
                          ),
                        ),
                        if (timeOf(steps[i]) != null && i <= reachedIndex)
                          Text(Bn.dateTime(timeOf(steps[i])!), style: t.bodySmall),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
