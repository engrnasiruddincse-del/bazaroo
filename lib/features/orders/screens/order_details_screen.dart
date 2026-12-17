import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/reason_sheet.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/rating_form.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/job.dart';
import '../../../data/models/order.dart';
import '../../cart/cart_controller.dart';
import '../../chat/chat_controller.dart';
import '../../products/products_controller.dart';
import '../../products/widgets/product_actions.dart';
import '../../work/job_widgets.dart';
import '../../work/jobs_controller.dart';
import '../orders_controller.dart';
import '../widgets/order_steps.dart';

class OrderDetailsScreen extends ConsumerStatefulWidget {
  const OrderDetailsScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends ConsumerState<OrderDetailsScreen> {
  bool _busy = false;

  Future<void> _cancel(Order o) async {
    final asSeller = o.sellerId == AppConstants.currentUserId;
    final reason = await askCancelReason(
      context,
      title: 'অর্ডার কেন বাতিল করছেন?',
      note: asSeller
          ? 'কারণটি ক্রেতা দেখবেন। বাতিল করলে আর ফেরানো যাবে না।'
          : 'কারণটি বিক্রেতা দেখবেন। বাতিল করলে আর ফেরানো যাবে না।',
      reasons: asSeller
          ? const [
              outOfStockReason,
              'ক্রেতা ফোন ধরছেন না',
              'এত দূরে পাঠাতে পারব না',
              'দাম বদলে গেছে',
            ]
          : const [
              'ভুল করে অর্ডার দিয়েছি',
              'ঠিকানা বা পরিমাণ ভুল হয়েছে',
              'অন্য জায়গা থেকে কিনেছি',
              'বিক্রেতা সাড়া দিচ্ছেন না',
              'এখন আর লাগবে না',
            ],
    );
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(ordersControllerProvider.notifier)
          .updateStatus(o.id, OrderStatus.cancelled, cancelReason: reason);
      if (mounted) {
        showAppSnack(context, 'অর্ডার বাতিল হয়েছে');
      }
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rate(Order o, int stars, String review) async {
    try {
      await ref
          .read(ordersControllerProvider.notifier)
          .rate(o.id, stars, review);
      if (mounted) {
        showAppSnack(
          context,
          'ধন্যবাদ! আপনার মতামত বিক্রেতার পাতায় দেখাবে।',
          kind: SnackKind.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  /// Puts the same goods back in the cart, at today's prices.
  void _again(Order o) {
    final cart = ref.read(cartControllerProvider.notifier);
    var added = 0;
    for (final item in o.items) {
      final p = ref.read(productByIdProvider(item.productId));
      if (p == null || !canOrder(p)) continue;
      cart.setQuantity(p, item.quantity);
      added++;
    }
    if (added < o.items.length) {
      showAppSnack(
        context,
        added == 0
            ? 'পণ্যটি এখন আর পাওয়া যাচ্ছে না'
            : 'কিছু পণ্য এখন আর পাওয়া যাচ্ছে না, বাকিগুলো কার্টে আছে',
        kind: added == 0 ? SnackKind.error : SnackKind.info,
      );
    }
    if (added > 0) context.push('/cart');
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
    final job = ref.watch(orderJobProvider(order.id));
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
                      Text(
                        order.status.label,
                        style: t.titleMedium?.copyWith(
                          color: order.status.color,
                        ),
                      ),
                      Text(
                        'অর্ডারের সময়: ${Bn.dateTime(order.createdAt)}',
                        style: t.bodySmall,
                      ),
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
                if (order.status == OrderStatus.cancelled)
                  ...[
                    _History(order: order),
                    if (order.cancelReason.isNotEmpty)
                      Text(
                        '${order.cancelledBy == order.sellerId ? 'বিক্রেতা' : 'ক্রেতা'} বাতিল করেছেন। কারণ: ${order.cancelReason}',
                        style: t.bodyLarge,
                      ),
                  ]
                else
                  OrderSteps(status: order.status, asSeller: asSeller),
                if (asSeller) ...[
                  const SizedBox(height: 14),
                  SellerOrderActions(order: order),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (job != null) ...[
            JobTracker(job: job),
            const SizedBox(height: 12),
          ],
          if (!asSeller && order.status == OrderStatus.delivered) ...[
            SurfaceCard(
              child: RatingForm(
                question: 'পণ্য কেমন পেলেন?',
                rating: order.rating,
                review: order.review,
                onSend: (stars, review) => _rate(order, stars, review),
              ),
            ),
            const SizedBox(height: 12),
          ],
          for (final (i, item) in order.items.indexed)
            SurfaceCard(
              margin: i == 0 ? null : const EdgeInsets.only(top: 8),
              onTap: () => context.push('/product/${item.productId}'),
              child: Row(
                children: [
                  AppImage(
                    item.image,
                    width: 64,
                    height: 64,
                    borderRadius: BorderRadius.circular(Radii.md),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, style: t.titleSmall),
                        Text(
                          '${Bn.number(item.quantity)} ${item.unit} × ${Bn.currency(item.unitPrice)}',
                          style: t.bodyMedium,
                        ),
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
                if (order.homeDelivery)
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
                Text(
                  asSeller ? 'ক্রেতার তথ্য' : 'বিক্রেতা ও ডেলিভারি',
                  style: t.titleMedium,
                ),
                const SizedBox(height: 8),
                _Row(
                  asSeller ? 'ক্রেতা' : 'বিক্রেতা',
                  asSeller ? order.buyerName : order.sellerName,
                ),
                _Row(
                  order.homeDelivery ? 'ডেলিভারি ঠিকানা' : 'ডেলিভারি',
                  order.homeDelivery
                      ? order.deliveryAddress
                      : 'ক্রেতা নিজে নিয়ে যাবেন',
                ),
                if (order.byCourier)
                  _Row(
                      'কুরিয়ার',
                      order.courierSlip.isEmpty
                          ? 'এখনো কুরিয়ারে দেওয়া হয়নি'
                          : order.courierSlip),
                if (order.note.isNotEmpty) _Row('নোট', order.note),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () {
                          final phone = asSeller
                              ? order.buyerPhone
                              : (seller?.phone ?? '');
                          if (phone.isEmpty) {
                            showAppSnack(
                              context,
                              'ফোন নম্বর পাওয়া যায়নি',
                              kind: SnackKind.error,
                            );
                            return;
                          }
                          openDialer(
                            context,
                            asSeller ? order.buyerName : order.sellerName,
                            phone,
                          );
                        },
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: const Text('কল করুন'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                        ),
                        onPressed: () async {
                          final conv = await ref
                              .read(chatControllerProvider.notifier)
                              .start(
                                otherUserId: asSeller
                                    ? order.buyerId
                                    : order.sellerId,
                                otherName: asSeller
                                    ? order.buyerName
                                    : order.sellerName,
                                otherAvatar: asSeller
                                    ? ''
                                    : (seller?.avatarUrl ?? ''),
                              );
                          if (context.mounted) context.push('/chat/${conv.id}');
                        },
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                        ),
                        label: const Text('মেসেজ'),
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
      bottomNavigationBar: _actions(order, asSeller, job),
    );
  }

  Widget? _actions(Order o, bool asSeller, Job? job) {
    final onTheWay = job?.status == JobStatus.started;
    final canCancel =
        !onTheWay && (asSeller ? o.status.isOpen : o.status.buyerCanCancel);
    final again = !asSeller && !o.status.isOpen;
    if (!canCancel && !again) return null;
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: SafeArea(
        top: false,
        child: again
            ? AppButton(
                label: 'আবার অর্ডার করুন',
                icon: Icons.replay_rounded,
                onPressed: () => _again(o),
              )
            : AppButton(
                label: 'অর্ডার বাতিল করুন',
                icon: Icons.cancel_outlined,
                outlined: asSeller,
                color: AppColors.error,
                loading: _busy,
                onPressed: () => _cancel(o),
              ),
      ),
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
            child: Text(
              label,
              style: t.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: bold ? t.titleMedium : t.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// What happened to a cancelled order, oldest first.
class _History extends StatelessWidget {
  const _History({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final e in order.history)
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: Icon(e.status.icon, color: e.status.color),
          title: Text(e.status.label),
          subtitle: Text(Bn.dateTime(e.at)),
        ),
    ],
  );
}
