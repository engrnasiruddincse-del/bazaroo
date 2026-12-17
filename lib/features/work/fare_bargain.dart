import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/commission.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/job.dart';
import '../../data/repositories/repository_providers.dart';
import 'job_widgets.dart';
import 'jobs_controller.dart';

/// Minus and plus around a fare, inside the allowed range.
class FareStepper extends StatelessWidget {
  const FareStepper(
      {super.key,
      required this.value,
      required this.suggested,
      required this.onChanged});
  final double value;
  final double suggested;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final r = Pricing.fareRange(suggested);
    void set(double v) => onChanged(v.clamp(r.low, r.high));
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              tooltip: 'দাম কমান',
              iconSize: 30,
              onPressed: value <= r.low ? null : () => set(value - r.step),
              icon: const Icon(Icons.remove_rounded),
            ),
            SizedBox(
              width: 150,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(Bn.currency(value),
                    style: t.headlineMedium?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700)),
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'দাম বাড়ান',
              iconSize: 30,
              onPressed: value >= r.high ? null : () => set(value + r.step),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
            '${Bn.currency(r.low)} থেকে ${Bn.currency(r.high)} এর মধ্যে বলা যাবে',
            textAlign: TextAlign.center,
            style: t.bodySmall),
      ],
    );
  }
}

/// What the passenger's price means for finding a driver.
String offerAdvice(double price, double suggested) =>
    price < suggested * Pricing.lowOffer
        ? 'কম দাম, চালক না-ও পেতে পারেন'
        : price > suggested
            ? 'বেশি দাম, চালক তাড়াতাড়ি পাবেন'
            : 'এই দামে চালক পাওয়া সহজ';

/// The passenger's side while the trip is open: own price and drivers'
/// answers, to pick one.
class PassengerOffers extends ConsumerStatefulWidget {
  const PassengerOffers({super.key, required this.job});
  final Job job;

  @override
  ConsumerState<PassengerOffers> createState() => _PassengerOffersState();
}

class _PassengerOffersState extends ConsumerState<PassengerOffers> {
  bool _busy = false;

  /// A new price not sent yet.
  double? _price;

  Future<void> _run(Future<void> Function(JobsController) action) async {
    setState(() => _busy = true);
    await tryJob(
        context, () => action(ref.read(jobsControllerProvider.notifier)));
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _choose(FareOffer o) async {
    final ok = await showConfirmDialog(
      context,
      title: '${o.worker.name} এর সঙ্গে যাবেন?',
      message:
          'ভাড়া ${Bn.currency(o.price)}। এরপর এই দাম আর বদলাবে না, যাত্রা শেষে নগদ দেবেন।',
      confirmLabel: 'হ্যাঁ, যাব',
      icon: Icons.handshake_rounded,
    );
    if (ok) await _run((c) => c.choose(widget.job, o));
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final suggested = job.suggested!;
    final t = Theme.of(context).textTheme;
    final offers = [...job.offers]..sort((a, b) => a.price.compareTo(b.price));
    final price = _price ?? job.price;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(jobHeadline(job), style: t.titleMedium),
        const SizedBox(height: 2),
        Text(
            offers.isEmpty
                ? 'কাছের চালকেরা আপনার দাম দেখছেন। উত্তর এখানে আসবে।'
                : 'দাম, রেটিং আর আসার সময় দেখে একজনকে বেছে নিন।',
            style: t.bodySmall),
        const SizedBox(height: 10),
        if (offers.isEmpty) ...[
          const LinearProgressIndicator(),
          if (ref.watch(appConfigProvider).isDemo)
            TextButton(
              onPressed: () => _run((c) => c.demoOffers(job.id)),
              child: const Text('ডেমো: চালকদের দাম দেখুন'),
            ),
        ],
        for (final o in offers)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OfferCard(
                offer: o,
                asked: job.price,
                onChoose: _busy ? null : () => _choose(o)),
          ),
        const SizedBox(height: 6),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('আপনার বলা দাম',
                  textAlign: TextAlign.center, style: t.titleSmall),
              const SizedBox(height: 6),
              FareStepper(
                  value: price,
                  suggested: suggested,
                  onChanged: (v) => setState(() => _price = v)),
              if (price != job.price) ...[
                const SizedBox(height: 10),
                AppButton(
                  label: 'নতুন দাম জানান',
                  icon: Icons.send_rounded,
                  outlined: true,
                  loading: _busy,
                  onPressed: () => _run((c) async {
                    await c.changePrice(job, price);
                    // Demo drivers answer the new price.
                    if (ref.read(appConfigProvider).isDemo) {
                      await c.demoOffers(job.id);
                    }
                    _price = null;
                  }),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard(
      {required this.offer, required this.asked, required this.onChoose});
  final FareOffer offer;
  final double asked;
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final w = offer.worker;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppAvatar(url: w.photo, name: w.name, size: 46),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w.name, style: t.titleSmall),
                    Text(
                        [
                          w.rating == null
                              ? 'নতুন চালক'
                              : '⭐ ${Bn.number(w.rating!)}',
                          if (offer.minutes != null)
                            '${Bn.digits(offer.minutes)} মিনিটে আসবেন',
                        ].join(' • '),
                        style: t.bodySmall),
                    if (w.plate.isNotEmpty)
                      Text(Bn.digits(w.plate), style: t.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Bn.currency(offer.price),
                      style: t.titleLarge
                          ?.copyWith(color: AppColors.primaryDark)),
                  if (offer.price <= asked)
                    Text('আপনার দামে রাজি',
                        style:
                            t.bodySmall?.copyWith(color: AppColors.success)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppButton(
              label: 'এই চালককে নিন',
              icon: Icons.check_rounded,
              onPressed: onChoose),
        ],
      ),
    );
  }
}

/// The driver's side of an open trip: agree, name another price, or wait.
class DriverOfferButtons extends ConsumerWidget {
  const DriverOfferButtons({
    super.key,
    required this.job,
    required this.busy,
    required this.run,
    required this.onTaken,
    this.minutes,
  });
  final Job job;
  final bool busy;
  final Future<void> Function(Future<void> Function()) run;
  final VoidCallback onTaken;

  /// Until the driver can be at the pickup.
  final int? minutes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final ctrl = ref.read(jobsControllerProvider.notifier);
    final mine = job.offers
        .where((o) => o.worker.id == AppConstants.currentUserId)
        .firstOrNull;
    if (mine != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(Radii.md)),
            child: Text(
                'আপনি ${Bn.currency(mine.price)} বলেছেন। যাত্রীর উত্তরের অপেক্ষা করুন।',
                style: t.titleSmall),
          ),
          if (ref.watch(appConfigProvider).isDemo)
            TextButton(
              onPressed: busy
                  ? null
                  : () => run(() async {
                        await ctrl.choose(job, mine);
                        onTaken();
                      }),
              child: const Text('ডেমো: যাত্রী রাজি হলেন'),
            ),
          TextButton(
            onPressed: busy ? null : () => run(() => ctrl.withdrawOffer(job)),
            child: const Text('দাম ফিরিয়ে নিন',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          label: '${Bn.currency(job.price)} ভাড়ায় রাজি',
          icon: Icons.check_rounded,
          loading: busy,
          onPressed: () =>
              run(() => ctrl.offer(job, job.price, minutes: minutes)),
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'অন্য দাম বলুন',
          icon: Icons.edit_rounded,
          outlined: true,
          onPressed: busy
              ? null
              : () async {
                  final price = await showModalBottomSheet<double>(
                    context: context,
                    useRootNavigator: true,
                    isScrollControlled: true,
                    builder: (_) => _PriceSheet(job: job),
                  );
                  if (price != null) {
                    await run(() => ctrl.offer(job, price, minutes: minutes));
                  }
                },
        ),
      ],
    );
  }
}

class _PriceSheet extends StatefulWidget {
  const _PriceSheet({required this.job});
  final Job job;

  @override
  State<_PriceSheet> createState() => _PriceSheetState();
}

class _PriceSheetState extends State<_PriceSheet> {
  late double _price = widget.job.suggested! > widget.job.price
      ? widget.job.suggested!
      : widget.job.price;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final j = widget.job;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('কত ভাড়া চান?',
                textAlign: TextAlign.center, style: t.titleLarge),
            const SizedBox(height: 4),
            Text(
                'যাত্রী বলেছেন ${Bn.currency(j.price)} • অ্যাপের হিসাব ${Bn.currency(j.suggested!)}',
                textAlign: TextAlign.center,
                style: t.bodyMedium),
            const SizedBox(height: 14),
            FareStepper(
                value: _price,
                suggested: j.suggested!,
                onChanged: (v) => setState(() => _price = v)),
            const SizedBox(height: 8),
            Text(
                'কমিশন বাদে আপনি পাবেন ${Bn.currency(j.work.earningsOn(_price))}',
                textAlign: TextAlign.center,
                style: t.titleSmall),
            const SizedBox(height: 16),
            AppButton(
                label: 'এই দাম জানান',
                icon: Icons.send_rounded,
                onPressed: () => Navigator.pop(context, _price)),
          ],
        ),
      ),
    );
  }
}
