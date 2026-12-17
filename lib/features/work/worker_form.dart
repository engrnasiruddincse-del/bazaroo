import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/commission.dart';
import '../../core/services/image_picker_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../services/services_controller.dart';
import 'job_widgets.dart';
import 'worker_profile.dart';

/// Choose delivering, driving, or both.
class WorkerForm extends ConsumerStatefulWidget {
  const WorkerForm({super.key, this.old, required this.onSaved});
  final WorkerProfile? old;
  final VoidCallback onSaved;

  @override
  ConsumerState<WorkerForm> createState() => _WorkerFormState();
}

class _WorkerFormState extends ConsumerState<WorkerForm> {
  late RiderType? _rider = widget.old?.riderType;
  late String? _vehicle = widget.old?.vehicleId;
  late final _plate = TextEditingController(text: widget.old?.plate);

  late String _photo = widget.old?.photo ?? '';

  /// Vans and easy bikes have no registration number.
  bool get _needsPlate =>
      _vehicle != null && !Pricing.noPlate.contains(_vehicle);

  @override
  void dispose() {
    _plate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_rider == null && _vehicle == null) {
      showAppSnack(context, 'কোন কাজ করবেন বেছে নিন', kind: SnackKind.error);
      return;
    }
    if (_needsPlate && _plate.text.trim().isEmpty) {
      showAppSnack(context, 'গাড়ির নম্বর দিন, যাত্রী এটি দেখে গাড়ি চিনবেন',
          kind: SnackKind.error);
      return;
    }
    await ref.read(workerProfileProvider.notifier).save(WorkerProfile(
        riderType: _rider,
        vehicleId: _vehicle,
        plate: _needsPlate ? _plate.text.trim() : '',
        photo: _photo,
        online: widget.old?.online ?? true));
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cats = ref.watch(serviceCategoriesProvider).asData?.value ?? const [];
    const fee = Pricing.nearDelivery;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('পণ্য পৌঁছে দিতে চান?', style: t.titleMedium),
        Text(
            'প্রতি ডেলিভারিতে ${Bn.currency(PaidWork.delivery.earningsOn(fee))} থেকে শুরু',
            style: t.bodySmall),
        const SizedBox(height: 8),
        for (final r in RiderType.values)
          _choice(r.emoji, r.label, r.hint, _rider == r,
              () => setState(() => _rider = _rider == r ? null : r)),
        const SizedBox(height: 16),
        Text('গাড়ি চালাতে চান?', style: t.titleMedium),
        Text(
            'ভাড়ার ${Bn.digits(100 - (PaidWork.trip.rate * 100).round())}% আপনার',
            style: t.bodySmall),
        const SizedBox(height: 8),
        for (final c in cats)
          if (Pricing.tripFares.containsKey(c.id))
            _choice(
                c.emoji,
                c.name,
                Pricing.tripFares[c.id]!.hint,
                _vehicle == c.id,
                () => setState(
                    () => _vehicle = _vehicle == c.id ? null : c.id)),
        if (_needsPlate) ...[
          const SizedBox(height: 6),
          TextField(
            controller: _plate,
            decoration:
                const InputDecoration(
                    labelText: 'গাড়ির নম্বর',
                    hintText: 'যেমন: ঢাকা মেট্রো-হ ৩৫-১২৩৪'),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            AppAvatar(url: _photo, size: 64),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => tryJob(context, () async {
                  final path = await ImagePickerService().pickOne(camera: true);
                  if (path != null && mounted) setState(() => _photo = path);
                }),
                icon: const Icon(Icons.photo_camera_rounded),
                label: Text(_photo.isEmpty ? 'আপনার ছবি দিন' : 'ছবি বদলান'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text('ছবি থাকলে গ্রাহক আপনাকে সহজে চিনবেন।', style: t.bodySmall),
        const SizedBox(height: 16),
        Text(
            'এটি ডেমো। আসল কাজ শুরুর আগে বাজারু আপনার পরিচয় একবার যাচাই করবে।',
            style: t.bodySmall),
        const SizedBox(height: 10),
        AppButton(
            label: widget.old == null ? 'কাজ শুরু করুন' : 'সংরক্ষণ করুন',
            icon: Icons.check_rounded,
            onPressed: _save),
      ],
    );
  }

  Widget _choice(String emoji, String label, String hint, bool on,
          VoidCallback onTap) =>
      Padding(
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
            title: Text(label),
            subtitle: hint.isEmpty ? null : Text(hint),
            trailing: Icon(
                on ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: on ? AppColors.primary : AppColors.textSubtle),
            onTap: onTap,
          ),
        ),
      );
}
