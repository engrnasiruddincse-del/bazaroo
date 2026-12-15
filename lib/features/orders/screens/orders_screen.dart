import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/order.dart';
import '../orders_controller.dart';
import '../widgets/order_card.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final _tabs =
      TabController(length: 2, vsync: this, initialIndex: widget.initialTab);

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
    final pendingSales = sales.asData?.value
            .where((o) => o.status == OrderStatus.pending)
            .length ??
        0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('অর্ডার'),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            const Tab(text: 'আমার কেনাকাটা'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('আমার বিক্রয়'),
                  if (pendingSales > 0) ...[
                    const SizedBox(width: 6),
                    Badge(
                      label: Text(Bn.digits(pendingSales)),
                      backgroundColor: AppColors.secondary,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _OrderList(value: purchases, asSeller: false),
          _OrderList(value: sales, asSeller: true),
        ],
      ),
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
          error: e, onRetry: () => ref.invalidate(ordersControllerProvider)),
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
                          child: Text(widget.asSeller ? 'পণ্য বিক্রি করুন' : 'কেনাকাটা শুরু করুন'),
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
                        itemBuilder: (_, i) =>
                            OrderCard(order: list[i], asSeller: widget.asSeller),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}
