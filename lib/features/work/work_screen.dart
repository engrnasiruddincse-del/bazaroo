import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/map_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/segmented_tabs.dart';
import '../../core/widgets/states.dart';
import '../../data/models/job.dart';
import '../../data/repositories/repository_providers.dart';
import '../maps/places.dart';
import '../products/widgets/product_actions.dart';
import 'earnings.dart';
import 'fare_bargain.dart';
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
    final here = ref.watch(myPositionProvider);
    final at = here.asData?.value;
    double away(Job j) => _kmTo(at, j) ?? double.infinity;
    // Nearest first; without a position the newest stay on top.
    final open = ref.watch(availableJobsProvider).toList();
    if (at != null) open.sort((a, b) => away(a).compareTo(away(b)));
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
        onRefresh: () {
          ref.invalidate(myPositionProvider);
          return ref.refresh(jobsControllerProvider.future);
        },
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
            if (tab == 0 && me.online && here.hasValue && at == null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OutlinedButton.icon(
                  onPressed: () => ref.invalidate(myPositionProvider),
                  icon: const Icon(Icons.my_location_rounded),
                  label: const Text('কাছের কাজ দেখতে লোকেশন চালু করুন'),
                ),
              ),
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
                  kmAway: j.status == JobStatus.open ? _kmTo(at, j) : null,
                  onAccepted: () => setState(() => _tab = 1),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

double? _kmTo(LatLng? from, Job j) => from == null || j.pickupAt == null
    ? null
    : MapService.straightKm(from, j.pickupAt!);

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
  const _WorkCard(
      {super.key, required this.job, required this.onAccepted, this.kmAway});
  final Job job;

  /// From the worker to the pickup, in a straight line.
  final double? kmAway;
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

  Future<String?> _askCode() => showDialog<String>(
        context: context,
        builder: (_) => _CodeDialog(
            hint: ref.read(appConfigProvider).isDemo
                ? widget.job.startCode
                : null),
      );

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
          if (widget.kmAway case final km?) ...[
            Text('আপনার থেকে ${Bn.distance(km, approximate: true)}',
                style: t.titleSmall?.copyWith(color: AppColors.info)),
            const SizedBox(height: 6),
          ],
          RouteLines(from: j.pickup, to: j.dropoff),
          if (j.status.isActive)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => tryJob(
                    context,
                    () => j.status == JobStatus.accepted
                        ? openDirections(j.pickup, j.pickupAt)
                        : openDirections(j.dropoff, j.dropoffAt)),
                icon: const Icon(Icons.directions_rounded),
                label: Text(j.status == JobStatus.accepted
                    ? j.isDelivery
                        ? 'বিক্রেতার কাছে যাওয়ার পথ'
                        : 'যাত্রীর কাছে যাওয়ার পথ'
                    : 'পৌঁছানোর পথ দেখুন'),
              ),
            ),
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
                    : j.openForOffers
                        ? 'যাত্রী বলেছেন ${Bn.currency(j.price)}, অ্যাপের হিসাব ${Bn.currency(j.suggested!)}।'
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
          if (j.openForOffers) ...[
            const SizedBox(height: 10),
            DriverOfferButtons(
              job: j,
              busy: _busy,
              run: _run,
              onTaken: widget.onAccepted,
              minutes: widget.kmAway == null
                  ? null
                  : math.max(1, (widget.kmAway! * 3).round()),
            ),
          ] else if (j.status.next != null) ...[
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
                if (j.status == JobStatus.accepted && j.startCode.isNotEmpty) {
                  final code = await _askCode();
                  if (code != null) await ctrl.advance(j, code: code);
                  return;
                }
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

/// The driver types the code the passenger reads out.
class _CodeDialog extends StatefulWidget {
  const _CodeDialog({this.hint});

  /// Demo only: there is no real passenger to ask.
  final String? hint;

  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _send() =>
      Navigator.pop(context, Bn.toLatinDigits(_code.text.trim()));

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: const Text('যাত্রীর কোড দিন'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('যাত্রীর ফোনে ৪ সংখ্যার কোড আছে। তাঁকে জিজ্ঞেস করে লিখুন।'),
            const SizedBox(height: 12),
            TextField(
              controller: _code,
              autofocus: true,
              maxLength: 4,
              buildCounter: bnCounter,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: Theme.of(context).textTheme.headlineSmall,
              onSubmitted: (_) => _send(),
            ),
            if (widget.hint != null)
              Text('ডেমো: কোড ${Bn.digits(widget.hint!)}',
                  style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('পরে')),
          FilledButton(onPressed: _send, child: const Text('যাত্রা শুরু')),
        ],
      );
}
