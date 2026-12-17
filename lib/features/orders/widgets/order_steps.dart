import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/services/speech_output.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/job.dart';
import '../../../data/models/order.dart';
import '../../products/widgets/product_actions.dart';
import '../../work/jobs_controller.dart';
import '../orders_controller.dart';

/// The three steps everyone sees: received → ready → done.
class OrderSteps extends StatelessWidget {
  const OrderSteps({super.key, required this.status, required this.asSeller});
  final OrderStatus status;
  final bool asSeller;

  @override
  Widget build(BuildContext context) {
    return StepsRow(step: status.step, labels: [
      asSeller ? 'অর্ডার এসেছে' : 'অর্ডার দিয়েছেন',
      'প্রস্তুত',
      asSeller ? 'বিক্রি সম্পন্ন' : 'হাতে পেয়েছেন',
    ], icons: const [
      Icons.notifications_active_rounded,
      Icons.inventory_2_rounded,
      Icons.handshake_rounded,
    ]);
  }
}

/// Three circles joined by a line, filled up to [step].
class StepsRow extends StatelessWidget {
  const StepsRow(
      {super.key,
      required this.step,
      required this.labels,
      required this.icons});

  /// Last reached step, or -1 for none.
  final int step;
  final List<String> labels;
  final List<IconData> icons;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _line(i > 0, i <= step)),
                    CircleAvatar(
                      radius: 20,
                      backgroundColor:
                          i <= step ? AppColors.primary : AppColors.surfaceMuted,
                      foregroundColor:
                          i <= step ? Colors.white : AppColors.textSubtle,
                      child: Icon(i < step ? Icons.check_rounded : icons[i],
                          size: 20),
                    ),
                    Expanded(child: _line(i < 2, i < step)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(labels[i],
                    textAlign: TextAlign.center,
                    style: t.titleSmall?.copyWith(
                        fontSize: 13,
                        color:
                            i <= step ? AppColors.text : AppColors.textSubtle)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _line(bool show, bool reached) => Container(
      height: 3,
      color: !show
          ? Colors.transparent
          : reached
              ? AppColors.primary
              : AppColors.border);
}

/// Sentence read aloud for one order.
String orderSpeech(Order o) =>
    '${o.status == OrderStatus.pending ? 'নতুন অর্ডার এসেছে। ' : ''}'
    '${o.buyerName}, ${o.items.map((i) => '${Bn.number(i.quantity)} ${i.unit} ${i.name}').join(', ')}। '
    'পণ্যের দাম ${Bn.number(o.subtotal)} টাকা। '
    '${o.homeDelivery ? 'ঠিকানা, ${o.deliveryAddress}।' : 'ক্রেতা নিজে এসে নিয়ে যাবেন।'}';

/// Listen, call and "next step" buttons for the seller.
class SellerOrderActions extends ConsumerStatefulWidget {
  const SellerOrderActions({super.key, required this.order});
  final Order order;

  @override
  ConsumerState<SellerOrderActions> createState() => _SellerOrderActionsState();
}

class _SellerOrderActionsState extends ConsumerState<SellerOrderActions> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final job = ref.watch(orderJobProvider(o.id));
    // Once a rider has the order, the rider finishes it.
    final next = job != null && job.status != JobStatus.open
        ? null
        : o.status.next;
    return Row(
      children: [
        IconButton.filledTonal(
          tooltip: 'শুনুন',
          style: _round,
          onPressed: () => _run(
              () => ref.read(speechOutputProvider).speak(orderSpeech(o))),
          icon: const Icon(Icons.volume_up_rounded),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: 'কল করুন',
          style: _round,
          onPressed: o.buyerPhone.isEmpty
              ? null
              : () => openDialer(context, o.buyerName, o.buyerPhone),
          icon: const Icon(Icons.call_rounded),
        ),
        if (next != null) ...[
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  padding: const EdgeInsets.symmetric(horizontal: 8)),
              onPressed: _busy
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      await _run(() => ref
                          .read(ordersControllerProvider.notifier)
                          .updateStatus(o.id, next));
                      if (mounted) setState(() => _busy = false);
                    },
              child: FittedBox(
                  fit: BoxFit.scaleDown, child: Text(job == null
                      ? o.status.nextAction
                      : 'নিজে পৌঁছে দিয়েছি')),
            ),
          ),
        ] else if (job != null) ...[
          const SizedBox(width: 10),
          Expanded(
              child: Text(jobHeadline(job),
                  style: Theme.of(context).textTheme.titleSmall)),
        ],
      ],
    );
  }

  static final _round = IconButton.styleFrom(
      fixedSize: const Size(50, 50),
      backgroundColor: AppColors.primaryLight,
      foregroundColor: AppColors.primaryDark);
}
