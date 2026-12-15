import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/segmented_tabs.dart';
import '../../core/widgets/states.dart';
import '../../data/models/job.dart';
import '../products/widgets/product_actions.dart';
import 'earnings.dart';
import 'job_widgets.dart';
import 'jobs_controller.dart';
import 'worker_form.dart';
import 'worker_profile.dart';

/// Home of riders and drivers: sign up first, then take and finish jobs.
class WorkScreen extends ConsumerStatefulWidget {
  const WorkScreen({super.key});

  @override
  ConsumerState<WorkScreen> createState() => _WorkScreenState();
}

class _WorkScreenState extends ConsumerState<WorkScreen> {
  int? _tab;
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(workerProfileProvider);
    if (me == null || _editing) {
      return Scaffold(
        appBar: AppBar(title: const Text('রাইডার বা চালক হোন')),
        body: WorkerForm(
            old: me, onSaved: () => setState(() => _editing = false)),
      );
    }
    final jobs = ref.watch(jobsControllerProvider);
    final open = ref.watch(availableJobsProvider);
    final mine = ref.watch(myJobsProvider);
    final active = mine.where((j) => j.status.isActive).toList();
    final done = mine.where((j) => j.status == JobStatus.done).toList();
    // Unfinished work comes first until a tab is picked.
    final tab = _tab ?? (active.isEmpty ? 0 : 1);
    final list = [open, active, done][tab];
    return Scaffold(
      appBar: AppBar(
        title: const Text('আমার কাজ'),
        actions: [
          IconButton(
            tooltip: 'তথ্য বদলান',
            onPressed: () => setState(() => _editing = true),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(jobsControllerProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: SwitchListTile(
                title: Text(me.online ? 'কাজ নিতে প্রস্তুত' : 'এখন বিরতি'),
                subtitle: const Text('বন্ধ রাখলে নতুন কাজ দেখাবে না'),
                value: me.online,
                onChanged: (v) => ref
                    .read(workerProfileProvider.notifier)
                    .save(me.withOnline(v)),
              ),
            ),
            const SizedBox(height: 10),
            const EarningsCard(),
            const SizedBox(height: 14),
            SegmentedTabs(
              labels: [
                'নতুন (${Bn.digits(open.length)})',
                'চলছে (${Bn.digits(active.length)})',
                'শেষ (${Bn.digits(done.length)})',
              ],
              index: tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: 14),
            if (jobs.hasError)
              ErrorState(
                  error: jobs.error!,
                  onRetry: () => ref.invalidate(jobsControllerProvider))
            else if (jobs.isLoading && !jobs.hasValue)
              const LoadingView()
            else if (list.isEmpty)
              EmptyState(
                compact: true,
                emoji: '🛵',
                title: switch (tab) {
                  0 => me.online
                      ? 'এখন নতুন কাজ নেই'
                      : 'নতুন কাজ দেখতে উপরের সুইচ চালু করুন',
                  1 => 'হাতে কোনো কাজ নেই',
                  _ => 'এখনো কোনো কাজ শেষ হয়নি',
                },
              ),
            for (final j in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _WorkCard(
                  key: ValueKey(j.id),
                  job: j,
                  onAccepted: () => setState(() => _tab = 1),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Today's income, opening the full account.
class EarningsCard extends ConsumerWidget {
  const EarningsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(earningsProvider);
    final t = Theme.of(context).textTheme;
    return SurfaceCard(
      onTap: () => context.push('/earnings'),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet_rounded,
              size: 34, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('আজকের আয়', style: t.bodySmall),
                Text(Bn.currency(e.onDay(DateTime.now())),
                    style: t.titleLarge
                        ?.copyWith(color: AppColors.primaryDark)),
                if (e.blocked)
                  Text('বকেয়া শোধ না করলে নতুন কাজ নেওয়া যাবে না',
                      style: t.bodySmall?.copyWith(color: AppColors.error)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _WorkCard extends ConsumerStatefulWidget {
  const _WorkCard({super.key, required this.job, required this.onAccepted});
  final Job job;
  final VoidCallback onAccepted;

  @override
  ConsumerState<_WorkCard> createState() => _WorkCardState();
}

class _WorkCardState extends ConsumerState<_WorkCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    await tryJob(context, action);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.job;
    final t = Theme.of(context).textTheme;
    final ctrl = ref.read(jobsControllerProvider.notifier);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(j.isDelivery ? '📦' : '🚗',
                  style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 8),
              Expanded(child: Text(j.title, style: t.titleSmall)),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('আপনি পাবেন', style: t.bodySmall),
                  Text(Bn.currency(j.earnings),
                      style: t.titleLarge
                          ?.copyWith(color: AppColors.primaryDark)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          RouteLines(from: j.pickup, to: j.dropoff),
          const SizedBox(height: 8),
          if (!j.isDelivery)
            Text(
                [
                  if (j.km != null) 'প্রায় ${Bn.number(j.km!)} কিমি',
                  j.scheduledAt == null
                      ? 'এখনই'
                      : Bn.dateTime(j.scheduledAt!),
                ].join(' • '),
                style: t.bodyMedium),
          if (j.note.isNotEmpty) Text('নোট: ${j.note}', style: t.bodySmall),
          if (j.status != JobStatus.done)
            Text(
                j.isDelivery
                    ? 'ক্রেতার কাছ থেকে নেবেন ${Bn.currency(j.goodsPrice + j.price)}। '
                        'বিক্রেতাকে দেবেন ${Bn.currency(j.goodsPrice)}।'
                    : 'যাত্রীর কাছ থেকে নেবেন ${Bn.currency(j.price)}।',
                style: t.bodyMedium),
          Text('এর মধ্যে বাজারু পাবে ${Bn.currency(j.commission)}',
              style: t.bodySmall),
          if (j.status.isActive) ...[
            const SizedBox(height: 10),
            if (j.isDelivery && j.status == JobStatus.accepted)
              _call('বিক্রেতা', j.sellerName, j.sellerPhone),
            _call(j.isDelivery ? 'ক্রেতা' : 'যাত্রী', j.customerName,
                j.customerPhone),
          ],
          if (j.status.next != null) ...[
            const SizedBox(height: 10),
            AppButton(
              loading: _busy,
              icon: Icons.check_rounded,
              label: switch (j.status) {
                JobStatus.open => 'কাজটি নেব',
                JobStatus.accepted =>
                  j.isDelivery ? 'পণ্য নিলাম' : 'যাত্রা শুরু',
                _ => j.isDelivery ? 'পৌঁছে দিলাম' : 'যাত্রা শেষ',
              },
              onPressed: () => _run(() async {
                if (j.status != JobStatus.open) return ctrl.advance(j);
                await ctrl.accept(j);
                widget.onAccepted();
              }),
            ),
          ],
          if (j.status == JobStatus.accepted)
            TextButton(
              onPressed: _busy ? null : () => _run(() => ctrl.release(j)),
              child: const Text('কাজটি ছেড়ে দিন',
                  style: TextStyle(color: AppColors.error)),
            ),
        ],
      ),
    );
  }

  Widget _call(String role, String name, String phone) => Row(
        children: [
          Expanded(child: Text('$role: $name')),
          if (phone.isNotEmpty)
            IconButton.filledTonal(
              tooltip: '$roleকে কল করুন',
              onPressed: () => openDialer(context, name, phone),
              icon: const Icon(Icons.call_rounded),
            ),
        ],
      );
}
