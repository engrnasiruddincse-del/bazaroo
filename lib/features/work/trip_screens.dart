import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/commission.dart';
import '../../core/services/map_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/states.dart';
import '../../data/models/job.dart';
import '../../data/models/spot.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';
import '../maps/place_picker.dart';
import '../maps/places.dart';
import '../maps/route_map.dart';
import '../products/widgets/product_actions.dart';
import '../services/services_controller.dart';
import 'fare_bargain.dart';
import 'job_widgets.dart';
import 'jobs_controller.dart';

String _duration(int minutes) => minutes < 60
    ? '${Bn.digits(minutes)} মিনিট'
    : [
        '${Bn.digits(minutes ~/ 60)} ঘণ্টা',
        if (minutes % 60 > 0) '${Bn.digits(minutes % 60)} মিনিট',
      ].join(' ');

/// Book a vehicle. The start comes from GPS and the distance from the map; the
/// passenger only says where to and picks a vehicle by its fare.
class TripBookingScreen extends ConsumerStatefulWidget {
  const TripBookingScreen({super.key, this.vehicleId});
  final String? vehicleId;

  @override
  ConsumerState<TripBookingScreen> createState() => _TripBookingScreenState();
}

class _TripBookingScreenState extends ConsumerState<TripBookingScreen> {
  /// Null until chosen: then the usual vehicle of the area is used.
  late String? _picked = Pricing.tripFares.containsKey(widget.vehicleId)
      ? widget.vehicleId
      : null;

  bool get _city => _from != null && isCity(_from!.at);
  List<String> get _vehicles {
    final list = Pricing.vehiclesFor(city: _city);
    final p = _picked;
    return p == null || list.contains(p) ? list : [p, ...list];
  }

  String get _vehicle => _picked ?? _vehicles.first;

  FareParts _fare(String vehicle, TripRoute route) =>
      Pricing.fareParts(vehicle, route.km,
          minutes: route.minutes, city: _city);

  /// The passenger's own price; null means the suggested one.
  double? _offer;

  double _price(double suggested) {
    if (!ref.read(appConfigProvider).bargaining) return suggested;
    final r = Pricing.fareRange(suggested);
    return (_offer ?? suggested).clamp(r.low, r.high);
  }

  final _note = TextEditingController();
  Spot? _from;
  Spot? _to;
  bool _locating = true;
  DateTime? _when;
  bool _sending = false;

  /// Closer than this is the same place.
  static const _minKm = 0.1;
  static const _maxKm = 1000;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    final spot = await ref.read(locatorProvider).spot();
    if (!mounted) return;
    setState(() {
      _locating = false;
      // A place picked meanwhile wins.
      _from ??= spot;
    });
  }

  Future<void> _pick({required bool start}) async {
    final spot = await pickPlace(context,
        title: start ? 'কোথা থেকে উঠবেন?' : 'কোথায় যাবেন?',
        near: (start ? _from ?? _to : _from)?.at);
    if (spot == null || !mounted) return;
    setState(() {
      start ? _from = spot : _to = spot;
      _offer = null;
    });
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final day = await showDatePicker(
        context: context,
        initialDate: _when ?? now,
        firstDate: now,
        lastDate: now.add(const Duration(days: 60)));
    if (day == null || !mounted) return;
    final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(
            _when ?? now.add(const Duration(hours: 1))));
    if (time == null || !mounted) return;
    final at = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (at.isBefore(now)) {
      showAppSnack(context, 'সামনের একটি সময় বেছে নিন', kind: SnackKind.error);
      return;
    }
    setState(() => _when = at);
  }

  Future<void> _send(TripRoute route) async {
    setState(() => _sending = true);
    final user = ref.read(authControllerProvider);
    final now = DateTime.now();
    final suggested = _fare(_vehicle, route).total;
    await tryJob(context, () async {
      final job = await ref.read(jobsControllerProvider.notifier).create(Job(
            id: 'j${now.microsecondsSinceEpoch}',
            kind: JobKind.trip,
            vehicleId: _vehicle,
            title: ref.read(serviceCategoryByIdProvider(_vehicle))?.name ??
                'গাড়ি',
            pickup: _from!.label,
            dropoff: _to!.label,
            pickupAt: _from!.at,
            dropoffAt: _to!.at,
            price: _price(suggested),
            suggested:
                ref.read(appConfigProvider).bargaining ? suggested : null,
            km: route.km,
            startCode: '${1000 + Random.secure().nextInt(9000)}',
            customerId: AppConstants.currentUserId,
            customerName: user?.name ?? 'আপনি',
            customerPhone: user?.phone ?? '',
            scheduledAt: _when,
            note: _note.text.trim(),
            createdAt: now,
          ));
      if (mounted) context.pushReplacement('/trip/${job.id}');
    });
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cats = ref.watch(serviceCategoriesProvider).asData?.value ?? const [];
    final bargaining = ref.watch(appConfigProvider).bargaining;
    final asked = _from != null && _to != null;
    final route =
        asked ? ref.watch(routeProvider((_from!.at, _to!.at))).asData?.value : null;
    final tooNear = route != null && route.km < _minKm;
    final tooFar = route != null && route.km > _maxKm;
    final ready = route != null && !tooNear && !tooFar;
    return Scaffold(
      appBar: AppBar(title: const Text('গাড়ি ডাকুন')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          RouteMap(
              from: _from?.at,
              to: _to?.at,
              line: route?.points ?? const []),
          const SizedBox(height: 12),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _place(
                  icon: Icons.trip_origin_rounded,
                  color: AppColors.primary,
                  label: 'কোথা থেকে',
                  spot: _from,
                  empty: _locating
                      ? 'আপনার জায়গা খোঁজা হচ্ছে…'
                      : 'চেপে জায়গা বেছে নিন',
                  onTap: () => _pick(start: true),
                ),
                const Divider(height: 1),
                _place(
                  icon: Icons.location_on_rounded,
                  color: AppColors.error,
                  label: 'কোথায় যাবেন?',
                  spot: _to,
                  empty: 'জায়গার নাম লিখুন বা বলুন',
                  onTap: () => _pick(start: false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (asked && route == null)
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: 10),
                Flexible(child: Text('পথ আর ভাড়া হিসাব হচ্ছে…')),
              ],
            )
          else if (tooNear || tooFar)
            Text(
                tooNear
                    ? 'দুটি জায়গা একই। কোথায় যাবেন আবার বেছে নিন।'
                    : 'জায়গাটি অনেক দূরে। আবার বেছে নিন।',
                textAlign: TextAlign.center,
                style: t.bodyLarge?.copyWith(color: AppColors.error))
          else if (route != null) ...[
            Text(
                '${Bn.number(route.km)} কিমি • প্রায় ${_duration(route.minutes)}',
                textAlign: TextAlign.center,
                style: t.titleMedium),
            if (route.estimated)
              Text('রাস্তার ম্যাপ পাওয়া যায়নি, তাই দূরত্ব আনুমানিক।',
                  textAlign: TextAlign.center, style: t.bodySmall),
          ],
          const SizedBox(height: 12),
          Text('কোন গাড়ি?', style: t.titleMedium),
          const SizedBox(height: 8),
          for (final id in _vehicles)
            for (final c in cats.where((c) => c.id == id))
              _vehicleTile(c.id, c.emoji, c.name,
                  ready ? _fare(c.id, route).total : null),
          if (ready) ...[
            const SizedBox(height: 4),
            _FareCard(
              parts: _fare(_vehicle, route),
              km: route.km,
              minutes: route.minutes,
              price: _price(_fare(_vehicle, route).total),
              onChanged: bargaining
                  ? (v) => setState(() => _offer = v)
                  : null,
            ),
          ],
          const SizedBox(height: 8),
          Text('কখন?', style: t.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('এখনই'),
                selected: _when == null,
                onSelected: (_) => setState(() => _when = null),
              ),
              ChoiceChip(
                label: Text(_when == null ? 'অন্য সময়' : Bn.dateTime(_when!)),
                selected: _when != null,
                onSelected: (_) => _pickTime(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _note,
            decoration:
                const InputDecoration(labelText: 'চালকের জন্য নোট (ঐচ্ছিক)'),
          ),
          const SizedBox(height: 12),
          Text(
              bargaining
                  ? 'চালক বেছে নিলে ভাড়া আর বদলাবে না। যাত্রা শেষে নগদ দেবেন।'
                  : 'ভাড়া আনুমানিক। যাত্রা শেষে নগদ দেবেন।',
              textAlign: TextAlign.center, style: t.bodySmall),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppButton(
            label: ready
                ? 'চালক খুঁজুন • ${Bn.currency(_price(_fare(_vehicle, route).total))}'
                : 'চালক খুঁজুন',
            icon: Icons.search_rounded,
            loading: _sending,
            onPressed: ready ? () => _send(route) : null,
          ),
        ),
      ),
    );
  }

  Widget _place({
    required IconData icon,
    required Color color,
    required String label,
    required Spot? spot,
    required String empty,
    required VoidCallback onTap,
  }) =>
      ListTile(
        leading: Icon(icon, color: color),
        title: Text(label, style: Theme.of(context).textTheme.bodySmall),
        subtitle: Text(spot?.label ?? empty,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: spot == null ? AppColors.textMuted : AppColors.text)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      );

  Widget _vehicleTile(String id, String emoji, String name, double? fare) {
    final on = _vehicle == id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: on ? AppColors.primaryLight : AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(
              color: on ? AppColors.primary : AppColors.border,
              width: on ? 2 : 1),
        ),
        child: ListTile(
          selected: on,
          leading: Text(emoji, style: const TextStyle(fontSize: 26)),
          title: Text(name),
          subtitle: Pricing.tripFares[id]!.hint.isEmpty
              ? null
              : Text(Pricing.tripFares[id]!.hint),
          trailing: Text(fare == null ? '৳ —' : Bn.currency(fare),
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: AppColors.primaryDark)),
          onTap: () => setState(() {
            _picked = id;
            _offer = null;
          }),
        ),
      ),
    );
  }
}

/// The suggested fare, what it is made of, and the passenger's own price.
class _FareCard extends StatelessWidget {
  const _FareCard({
    required this.parts,
    required this.km,
    required this.minutes,
    required this.price,
    required this.onChanged,
  });
  final FareParts parts;
  final double km;
  final int minutes;
  final double price;

  /// Null when the fare is fixed.
  final ValueChanged<double>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final sum = parts.start + parts.distance + parts.time;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('অ্যাপের হিসাবে ভাড়া ${Bn.currency(parts.total)}',
              textAlign: TextAlign.center, style: t.titleMedium),
          const SizedBox(height: 2),
          Text(
              sum < parts.total - 5
                  ? 'এই গাড়ির সর্বনিম্ন ভাড়া'
                  : [
                      'শুরু ${Bn.currency(parts.start)}',
                      '${Bn.number(km)} কিমি ${Bn.currency(parts.distance.round())}',
                      if (parts.time > 0)
                        '${Bn.digits(minutes)} মিনিট ${Bn.currency(parts.time.round())}',
                    ].join(' + '),
              textAlign: TextAlign.center,
              style: t.bodySmall),
          if (onChanged case final change?) ...[
            const Divider(height: 24),
            Text('আপনি কত দেবেন?',
                textAlign: TextAlign.center, style: t.titleSmall),
            const SizedBox(height: 6),
            FareStepper(
                value: price, suggested: parts.total, onChanged: change),
            const SizedBox(height: 6),
            Text(offerAdvice(price, parts.total),
                textAlign: TextAlign.center,
                style: t.titleSmall?.copyWith(
                    color: price < parts.total * Pricing.lowOffer
                        ? AppColors.secondaryDark
                        : AppColors.primaryDark)),
          ],
        ],
      ),
    );
  }
}

/// One booked trip, followed by the passenger.
class TripScreen extends ConsumerWidget {
  const TripScreen({super.key, required this.id});
  final String id;

  static const _cancelReasons = [
    'চালক পাচ্ছি না', 'চালক দেরি করছেন', 'চালক বেশি ভাড়া চাইছেন',
    'ভুল জায়গা দিয়েছি', 'এখন আর যাব না', //
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final job = ref.watch(jobByIdProvider(id));
    final t = Theme.of(context).textTheme;
    if (job == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ref.watch(jobsControllerProvider).isLoading
            ? const LoadingView()
            : const EmptyState(emoji: '🚗', title: 'যাত্রাটি পাওয়া যায়নি'),
      );
    }
    final LatLng? from = job.pickupAt;
    final LatLng? to = job.dropoffAt;
    final onTheWay =
        job.status == JobStatus.open || job.status.isActive;
    final line = from == null || to == null
        ? null
        : ref.watch(routeProvider((from, to))).asData?.value;
    return Scaffold(
      appBar: AppBar(title: Text(job.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (from != null && to != null && onTheWay) ...[
            RouteMap(
                from: from,
                to: to,
                line: line?.points ?? const [],
                height: 180),
            const SizedBox(height: 12),
          ],
          if (job.status == JobStatus.accepted &&
              job.startCode.isNotEmpty) ...[
            SurfaceCard(
              child: Column(
                children: [
                  Text('যাত্রা শুরুর কোড', style: t.titleSmall),
                  Text(Bn.digits(job.startCode),
                      style: t.headlineMedium?.copyWith(
                          color: AppColors.primaryDark,
                          letterSpacing: 8,
                          fontWeight: FontWeight.w700)),
                  Text(
                      'আগে গাড়ির নম্বর ও চালককে মিলিয়ে নিন। ঠিক থাকলে গাড়িতে উঠে চালককে কোডটি বলুন।',
                      textAlign: TextAlign.center,
                      style: t.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (job.openForOffers)
            PassengerOffers(key: ValueKey(job.id), job: job)
          else
            JobTracker(job: job),
          const SizedBox(height: 12),
          if (job.status.isActive) ...[
            AppButton(
              label: 'পরিবারকে যাত্রার তথ্য পাঠান',
              icon: Icons.share_rounded,
              onPressed: () => _share(context, job),
            ),
            const SizedBox(height: 8),
            AppButton(
              label: 'বিপদে ৯৯৯ এ কল করুন',
              icon: Icons.emergency_rounded,
              color: AppColors.error,
              onPressed: () => openDialer(context, 'জরুরি সেবা', '999'),
            ),
            const SizedBox(height: 12),
          ],
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RouteLines(from: job.pickup, to: job.dropoff),
                const Divider(height: 24),
                Text(
                    'সময়: ${job.scheduledAt == null ? 'এখনই' : Bn.dateTime(job.scheduledAt!)}'),
                if (job.km != null) Text('দূরত্ব: ${Bn.number(job.km!)} কিমি'),
                if (job.note.isNotEmpty) Text('নোট: ${job.note}'),
                if (job.cancelReason.isNotEmpty)
                  Text('বাতিলের কারণ: ${job.cancelReason}'),
                const SizedBox(height: 6),
                Text(
                    '${job.suggested == null ? 'আনুমানিক ভাড়া' : job.openForOffers ? 'আপনার বলা ভাড়া' : 'ঠিক হওয়া ভাড়া'} ${Bn.currency(job.price)} • নগদ',
                    style:
                        t.titleMedium?.copyWith(color: AppColors.primaryDark)),
              ],
            ),
          ),
          if (job.status == JobStatus.open ||
              job.status == JobStatus.accepted) ...[
            const SizedBox(height: 16),
            AppButton(
              label: 'যাত্রা বাতিল করুন',
              icon: Icons.cancel_outlined,
              outlined: true,
              onPressed: () async {
                final reason = await _askReason(context);
                if (reason != null && context.mounted) {
                  await tryJob(
                      context,
                      () => ref
                          .read(jobsControllerProvider.notifier)
                          .cancel(job, reason: reason));
                }
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<String?> _askReason(BuildContext context) =>
      showModalBottomSheet<String>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('কেন বাতিল করছেন?',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 8),
                for (final r in _cancelReasons)
                  ListTile(
                      title: Text(r), onTap: () => Navigator.pop(ctx, r)),
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('বাতিল করব না')),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      );

  Future<void> _share(BuildContext context, Job job) async {
    final text = tripMessage(job);
    try {
      await openLink(Uri.https('wa.me', '/', {'text': text}));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) {
        showAppSnack(context, 'WhatsApp খোলা যায়নি। তথ্য কপি হয়েছে, মেসেজে পেস্ট করুন।');
      }
    }
  }
}

/// What the family gets: who, which vehicle, from where to where. The start
/// code stays out.
String tripMessage(Job job) => [
      'আমি ${job.title} নিয়ে যাচ্ছি।',
      'চালক: ${job.workerName}, ${Bn.digits(job.workerPhone)}',
      if (job.workerPlate.isNotEmpty) 'গাড়ির নম্বর: ${job.workerPlate}',
      'কোথা থেকে: ${job.pickup}',
      'কোথায়: ${job.dropoff}',
      'পথ: ${Uri.https('www.google.com', '/maps/dir/', {
            'api': '1',
            'origin': mapsPlace(job.pickup, job.pickupAt),
            'destination': mapsPlace(job.dropoff, job.dropoffAt),
          })}',
    ].join('\n');
