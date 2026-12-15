import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/commission.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/states.dart';
import '../../data/models/job.dart';
import '../authentication/auth_controller.dart';
import '../location/location_controller.dart';
import '../services/services_controller.dart';
import 'job_widgets.dart';
import 'jobs_controller.dart';

/// Book a vehicle: which, from, to, how far, when. The fare shows at once.
class TripBookingScreen extends ConsumerStatefulWidget {
  const TripBookingScreen({super.key, this.vehicleId});
  final String? vehicleId;

  @override
  ConsumerState<TripBookingScreen> createState() => _TripBookingScreenState();
}

class _TripBookingScreenState extends ConsumerState<TripBookingScreen> {
  final _form = GlobalKey<FormState>();
  late String _vehicle = Pricing.tripFares.containsKey(widget.vehicleId)
      ? widget.vehicleId!
      : Pricing.tripFares.keys.first;
  late final _from = TextEditingController(
      text: ref.read(locationControllerProvider).location?.shortLabel);
  final _to = TextEditingController();
  final _km = TextEditingController();
  final _note = TextEditingController();
  DateTime? _when;
  bool _sending = false;

  @override
  void dispose() {
    for (final c in [_from, _to, _km, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  double? get _distance {
    final v = Bn.parseNumber(_km.text);
    return v != null && v > 0 && v <= 1000 ? v : null;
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
    final at =
        DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (at.isBefore(now)) {
      showAppSnack(context, 'সামনের একটি সময় বেছে নিন', kind: SnackKind.error);
      return;
    }
    setState(() => _when = at);
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _sending = true);
    final user = ref.read(authControllerProvider);
    final now = DateTime.now();
    await tryJob(context, () async {
      final job = await ref.read(jobsControllerProvider.notifier).create(Job(
            id: 'j${now.microsecondsSinceEpoch}',
            kind: JobKind.trip,
            vehicleId: _vehicle,
            title: ref.read(serviceCategoryByIdProvider(_vehicle))?.name ??
                'গাড়ি',
            pickup: _from.text.trim(),
            dropoff: _to.text.trim(),
            price: Pricing.tripFare(_vehicle, _distance!),
            km: _distance,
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
    final km = _distance;
    return Scaffold(
      appBar: AppBar(title: const Text('গাড়ি ডাকুন')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('কোন গাড়ি?', style: t.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in cats)
                  if (Pricing.tripFares.containsKey(c.id))
                    ChoiceChip(
                      label: Text('${c.emoji} ${c.name}'),
                      selected: _vehicle == c.id,
                      onSelected: (_) => setState(() => _vehicle = c.id),
                    ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _from,
              decoration: const InputDecoration(
                  labelText: 'কোথা থেকে?',
                  prefixIcon: Icon(Icons.trip_origin_rounded)),
              validator: (v) => Validators.required(v, 'যাত্রা শুরুর জায়গা'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _to,
              decoration: const InputDecoration(
                  labelText: 'কোথায় যাবেন?',
                  prefixIcon: Icon(Icons.location_on_rounded)),
              validator: (v) => Validators.required(v, 'যাওয়ার জায়গা'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _km,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'আনুমানিক কত কিলোমিটার?',
                  prefixIcon: Icon(Icons.straighten_rounded)),
              onChanged: (_) => setState(() {}),
              validator: (_) =>
                  _distance == null ? 'কত কিলোমিটার লিখুন বা বেছে নিন' : null,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final v in const [2, 5, 10, 20, 50])
                  ActionChip(
                    label: Text('${Bn.digits(v)} কিমি'),
                    onPressed: () => setState(() => _km.text = Bn.digits(v)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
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
                  label: Text(
                      _when == null ? 'অন্য সময়' : Bn.dateTime(_when!)),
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
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(Radii.lg)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('আনুমানিক ভাড়া', style: t.titleSmall),
                        Text('যাত্রা শেষে নগদ দেবেন', style: t.bodySmall),
                      ],
                    ),
                  ),
                  Text(
                      km == null
                          ? '৳ —'
                          : Bn.currency(Pricing.tripFare(_vehicle, km)),
                      style: t.headlineSmall?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppButton(
                label: 'চালক খুঁজুন',
                icon: Icons.search_rounded,
                loading: _sending,
                onPressed: _send),
          ],
        ),
      ),
    );
  }
}

/// One booked trip, followed by the passenger.
class TripScreen extends ConsumerWidget {
  const TripScreen({super.key, required this.id});
  final String id;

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
    return Scaffold(
      appBar: AppBar(title: Text(job.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          JobTracker(job: job),
          const SizedBox(height: 12),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RouteLines(from: job.pickup, to: job.dropoff),
                const Divider(height: 24),
                Text(
                    'সময়: ${job.scheduledAt == null ? 'এখনই' : Bn.dateTime(job.scheduledAt!)}'),
                if (job.note.isNotEmpty) Text('নোট: ${job.note}'),
                const SizedBox(height: 6),
                Text('আনুমানিক ভাড়া ${Bn.currency(job.price)} • নগদ',
                    style: t.titleMedium
                        ?.copyWith(color: AppColors.primaryDark)),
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
                final ok = await showConfirmDialog(context,
                    title: 'বাতিল করবেন?',
                    message: 'যাত্রাটি বাতিল হয়ে যাবে।',
                    destructive: true);
                if (ok && context.mounted) {
                  await tryJob(
                      context,
                      () => ref
                          .read(jobsControllerProvider.notifier)
                          .cancel(job));
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}
