import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/commission.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/reason_sheet.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/service.dart';
import '../../products/widgets/product_actions.dart';
import '../services_controller.dart';

/// Service bookings and shop orders, as customer and as business owner.
class BookingsScreen extends ConsumerWidget {
  const BookingsScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(bookingsControllerProvider);
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('সেবা ও দোকানের বুকিং'),
          bottom: const TabBar(tabs: [
            Tab(text: 'আমি নিয়েছি'),
            Tab(text: 'গ্রাহকের অনুরোধ'),
          ]),
        ),
        body: value.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorState(
              error: e,
              onRetry: () => ref.invalidate(bookingsControllerProvider)),
          data: (all) => TabBarView(children: [
            for (final asOwner in [false, true])
              BookingList(all: all, asOwner: asOwner),
          ]),
        ),
      ),
    );
  }
}

/// Bookings the user made, or ([asOwner]) received.
class BookingList extends StatelessWidget {
  const BookingList({super.key, required this.all, required this.asOwner});
  final List<Booking> all;
  final bool asOwner;

  @override
  Widget build(BuildContext context) {
    final list = [
      for (final b in all)
        if ((asOwner ? b.businessOwnerId : b.customerId) ==
            AppConstants.currentUserId)
          b,
    ];
    if (list.isEmpty) {
      return EmptyState(
        emoji: asOwner ? '🏪' : '🛠️',
        title: asOwner ? 'এখনো কোনো অনুরোধ নেই' : 'এখনো কোনো বুকিং নেই',
        message: asOwner
            ? 'আপনার সেবা বা দোকান যোগ করলে গ্রাহকের অনুরোধ এখানে আসবে।'
            : 'সেবা পাতা থেকে মেকানিক, পার্লার বা দোকান বেছে নিন।',
        actions: [
          FilledButton(
            onPressed: () => asOwner
                ? context.push('/add-business')
                : context.push('/services'),
            child: Text(asOwner ? 'ব্যবসা যোগ করুন' : 'সেবা খুঁজুন'),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _BookingCard(booking: list[i], asOwner: asOwner),
    );
  }
}

class _BookingCard extends ConsumerWidget {
  const _BookingCard({required this.booking, required this.asOwner});
  final Booking booking;
  final bool asOwner;

  Future<void> _set(
      BuildContext context, WidgetRef ref, BookingStatus status) async {
    String? reason;
    if (status == BookingStatus.cancelled) {
      reason = await askCancelReason(
        context,
        note: asOwner
            ? 'কারণটি গ্রাহক দেখবেন। বাতিল করলে আর ফেরানো যাবে না।'
            : 'কারণটি ${booking.businessName} দেখবে। বাতিল করলে আর ফেরানো যাবে না।',
        reasons: asOwner
            ? [
                booking.kind == BusinessKind.shop
                    ? 'পণ্য শেষ হয়ে গেছে'
                    : 'ওই সময়ে ব্যস্ত আছি',
                'এত দূরে যেতে পারব না',
                'গ্রাহক ফোন ধরছেন না',
              ]
            : const [
                'ভুল করে দিয়েছি',
                'সময় বা ঠিকানা ভুল হয়েছে',
                'সাড়া পাচ্ছি না',
                'এখন আর লাগবে না',
              ],
      );
      if (reason == null) return;
    }
    try {
      await ref
          .read(bookingsControllerProvider.notifier)
          .setStatus(booking, status, cancelReason: reason);
    } catch (e) {
      if (context.mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    final t = Theme.of(context).textTheme;
    final next = b.status.next;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(asOwner ? b.customerName : b.businessName,
                    maxLines: 2, style: t.titleSmall),
              ),
              const SizedBox(width: 8),
              StatusChip(label: b.status.label(b.kind), color: b.status.color),
            ],
          ),
          if (asOwner) Text(b.businessName, style: t.bodySmall),
          const SizedBox(height: 8),
          for (final l in b.lines)
            Text('${l.name} × ${l.amount}'),
          const SizedBox(height: 4),
          Text('মোট ${Bn.currency(b.total)} • নগদ',
              style: t.titleSmall?.copyWith(color: AppColors.primaryDark)),
          if (asOwner && b.kind == BusinessKind.service)
            Text(
                'আপনি পাবেন ${Bn.currency(PaidWork.service.earningsOn(b.total))} • বাজারু ${Bn.currency(PaidWork.service.commissionOn(b.total))}',
                style: t.bodyMedium),
          if (b.needsMeals)
            Text(asOwner ? 'খাবার গ্রাহক দেবেন' : 'কাজের লোকের খাবার আপনি দেবেন',
                style: t.bodyMedium),
          if (b.scheduledAt != null)
            Text('সময়: ${Bn.dateTime(b.scheduledAt!)}', style: t.bodySmall),
          Text('ঠিকানা: ${b.address}', style: t.bodySmall),
          if (b.note.isNotEmpty) Text('নোট: ${b.note}', style: t.bodySmall),
          if (b.cancelReason.isNotEmpty)
            Text('বাতিলের কারণ: ${b.cancelReason}', style: t.bodyMedium),
          if (asOwner && b.status.isOpen && next != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  style: _compact,
                  onPressed: () => _set(context, ref, next),
                  child: Text(switch (next) {
                    BookingStatus.accepted => 'গ্রহণ করুন',
                    BookingStatus.inProgress =>
                      b.kind == BusinessKind.shop ? 'ডেলিভারিতে পাঠান' : 'কাজ শুরু',
                    _ => 'সম্পন্ন করুন',
                  }),
                ),
                if (b.customerPhone.isNotEmpty)
                  OutlinedButton(
                    style: _compact,
                    onPressed: () => openDialer(
                        context, b.customerName, b.customerPhone),
                    child: const Text('কল'),
                  ),
                if (b.status == BookingStatus.requested)
                  TextButton(
                    onPressed: () =>
                        _set(context, ref, BookingStatus.cancelled),
                    child: const Text('ফিরিয়ে দিন',
                        style: TextStyle(color: AppColors.error)),
                  ),
              ],
            ),
          ],
          if (!asOwner && b.status.customerCanCancel)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _set(context, ref, BookingStatus.cancelled),
                child: const Text('বাতিল করুন',
                    style: TextStyle(color: AppColors.error)),
              ),
            ),
          if (!asOwner && b.status == BookingStatus.done) ...[
            const Divider(height: 20),
            Text(b.rating == null ? 'সেবা কেমন ছিল?' : 'আপনার রেটিং',
                style: t.bodySmall),
            Wrap(
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: '${Bn.digits(i)} তারা',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => ref
                        .read(bookingsControllerProvider.notifier)
                        .rate(b, i),
                    icon: Icon(
                      i <= (b.rating ?? 0)
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: AppColors.secondary,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static final _compact = ButtonStyle(
    minimumSize: WidgetStateProperty.all(const Size(64, 44)),
  );
}
