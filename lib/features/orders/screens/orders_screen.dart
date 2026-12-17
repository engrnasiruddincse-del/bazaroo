import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/segmented_tabs.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/order.dart';
import '../../services/screens/bookings_screen.dart';
import '../../services/services_controller.dart';
import '../../work/job_widgets.dart';
import '../../work/jobs_controller.dart';
import '../orders_controller.dart';
import '../widgets/order_card.dart';

/// Everything ordered, sold, booked or ridden. The "অর্ডার" tab, also opened
/// as a page of its own.
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(
    length: 4,
    vsync: this,
    initialIndex: widget.initialTab,
  );

  @override
  void didUpdateWidget(covariant OrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tabs.animateTo(widget.initialTab);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final purchases = ref.watch(purchasesProvider);
    final sales = ref.watch(salesProvider);
    final pendingSales =
        sales.asData?.value
            .where((o) => o.status == OrderStatus.pending)
            .length ??
        0;
    final pendingBookings = ref.watch(pendingIncomingBookingsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('অর্ডার'),
        bottom: TabBar(
          controller: _tabs,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          tabs: [
            const Tab(text: 'কেনাকাটা'),
            _CountTab('বিক্রি', pendingSales),
            _CountTab('বুকিং', pendingBookings),
            const Tab(text: 'যাত্রা'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _OrderList(value: purchases, asSeller: false),
          _OrderList(value: sales, asSeller: true),
          const _Bookings(),
          const _Trips(),
        ],
      ),
    );
  }
}

class _CountTab extends StatelessWidget {
  const _CountTab(this.label, this.count);
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Tab(
    child: FittedBox(
      child: Row(
        children: [
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 6),
            Badge(
              label: Text(Bn.digits(count)),
              backgroundColor: AppColors.secondary,
            ),
          ],
        ],
      ),
    ),
  );
}

class _Bookings extends ConsumerStatefulWidget {
  const _Bookings();

  @override
  ConsumerState<_Bookings> createState() => _BookingsState();
}

class _BookingsState extends ConsumerState<_Bookings> {
  /// Opens on the customers' requests when some are waiting.
  late bool _asOwner = ref.read(pendingIncomingBookingsProvider) > 0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: SegmentedTabs(
          labels: const ['আমি নিয়েছি', 'গ্রাহকের অনুরোধ'],
          index: _asOwner ? 1 : 0,
          onChanged: (i) => setState(() => _asOwner = i == 1),
        ),
      ),
      Expanded(
        child: ref
            .watch(bookingsControllerProvider)
            .when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(bookingsControllerProvider),
              ),
              data: (all) => BookingList(all: all, asOwner: _asOwner),
            ),
      ),
    ],
  );
}

class _Trips extends ConsumerWidget {
  const _Trips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref.watch(jobsControllerProvider);
    if (jobs.hasError && !jobs.hasValue) {
      return ErrorState(
        error: jobs.error!,
        onRetry: () => ref.invalidate(jobsControllerProvider),
      );
    }
    if (!jobs.hasValue) return const LoadingView();
    final trips = ref.watch(myTripsProvider);
    if (trips.isEmpty) {
      return EmptyState(
        emoji: '🛵',
        title: 'এখনো কোনো যাত্রা নেই',
        message: 'মোটরসাইকেল, সিএনজি বা গাড়ি ডাকলে এখানে দেখাবে।',
        actions: [
          FilledButton(
            onPressed: () => context.push('/transport'),
            child: const Text('গাড়ি ডাকুন'),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: trips.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => TripTile(job: trips[i]),
    );
  }
}

class _OrderList extends ConsumerStatefulWidget {
  const _OrderList({required this.value, required this.asSeller});
  final AsyncValue<List<Order>> value;
  final bool asSeller;

  @override
  ConsumerState<_OrderList> createState() => _OrderListState();
}

class _OrderListState extends ConsumerState<_OrderList>
    with AutomaticKeepAliveClientMixin {
  /// null = all, true = running, false = completed/cancelled
  bool? _open;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.value.when(
      loading: () => const LoadingView(message: 'অর্ডার লোড হচ্ছে...'),
      error: (e, _) => ErrorState(
        error: e,
        onRetry: () => ref.invalidate(ordersControllerProvider),
      ),
      data: (all) {
        final list = _open == null
            ? all
            : all.where((o) => o.status.isOpen == _open).toList();
        return Column(
          children: [
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                children: [
                  for (final (label, value) in [
                    ('সব (${Bn.digits(all.length)})', null),
                    ('চলমান', true),
                    ('সম্পন্ন/বাতিল', false),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: _open == value,
                        onSelected: (_) => setState(() => _open = value),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? EmptyState(
                      emoji: widget.asSeller ? '🏪' : '🛒',
                      title: widget.asSeller
                          ? 'এখনো কোনো বিক্রয় অর্ডার নেই'
                          : 'এখনো কিছু কেনা হয়নি',
                      message: widget.asSeller
                          ? 'পণ্য প্রকাশ করলে ক্রেতাদের অর্ডার এখানে দেখাবে।'
                          : 'পছন্দের পণ্য খুঁজে অর্ডার করুন।',
                      actions: [
                        FilledButton(
                          onPressed: () => widget.asSeller
                              ? context.push('/add-product')
                              : context.go('/home'),
                          child: Text(
                            widget.asSeller
                                ? 'পণ্য বিক্রি করুন'
                                : 'কেনাকাটা শুরু করুন',
                          ),
                        ),
                      ],
                    )
                  : RefreshIndicator(
                      onRefresh: () async =>
                          ref.invalidate(ordersControllerProvider),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => OrderCard(
                          order: list[i],
                          asSeller: widget.asSeller,
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}
