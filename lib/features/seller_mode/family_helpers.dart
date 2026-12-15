import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/storage/local_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/states.dart';
import '../../data/repositories/repository_providers.dart';
import '../products/widgets/product_actions.dart';

enum HelperRight {
  products('পণ্য দেওয়া ও বদলানো'),
  orders('অর্ডার দেখা ও প্রস্তুত করা'),
  messages('মেসেজের উত্তর দেওয়া');

  const HelperRight(this.label);
  final String label;
}

class FamilyHelper {
  const FamilyHelper(
      {required this.name, required this.phone, required this.rights});
  final String name;
  final String phone;
  final Set<HelperRight> rights;

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'rights': rights.map((r) => r.name).toList(),
      };

  factory FamilyHelper.fromJson(Map<String, dynamic> j) => FamilyHelper(
        name: j['name'] as String,
        phone: j['phone'] as String,
        rights: {
          for (final r in HelperRight.values)
            if ((j['rights'] as List).contains(r.name)) r,
        },
      );
}

/// Kept on this phone. A backend must enforce these rights before a helper
/// can really sign in and act for the owner.
class FamilyHelpersController extends Notifier<List<FamilyHelper>> {
  @override
  List<FamilyHelper> build() {
    final raw =
        ref.watch(localStorageProvider).getJson(LocalStorage.kFamilyHelpers);
    if (raw is! List) return const [];
    return [
      for (final e in raw)
        FamilyHelper.fromJson(Map<String, dynamic>.from(e as Map)),
    ];
  }

  Future<void> _set(List<FamilyHelper> list) async {
    state = list;
    await ref.read(localStorageProvider).setJson(
        LocalStorage.kFamilyHelpers, list.map((h) => h.toJson()).toList());
  }

  /// Adds a helper, or replaces the one with the same number.
  Future<void> save(FamilyHelper h) =>
      _set([...state.where((x) => x.phone != h.phone), h]);

  Future<void> remove(String phone) =>
      _set(state.where((x) => x.phone != phone).toList());
}

final familyHelpersProvider =
    NotifierProvider<FamilyHelpersController, List<FamilyHelper>>(
        FamilyHelpersController.new);

class FamilyHelpersScreen extends ConsumerWidget {
  const FamilyHelpersScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref,
      [FamilyHelper? old]) async {
    final h = await showModalBottomSheet<FamilyHelper>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _HelperForm(old: old),
    );
    if (h == null) return;
    final c = ref.read(familyHelpersProvider.notifier);
    if (old != null && old.phone != h.phone) await c.remove(old.phone);
    await c.save(h);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final helpers = ref.watch(familyHelpersProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('পরিবারের সাহায্যকারী')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.secondaryLight,
              borderRadius: BorderRadius.circular(Radii.lg),
            ),
            child: Text(
                'এখন সাহায্যকারীর নাম ও অনুমতি ঠিক করে রাখা যাবে। তিনি নিজের ফোন থেকে আপনার দোকান চালাতে পারবেন অনলাইন সার্ভার চালু হলে।',
                style: t.bodyMedium),
          ),
          const SizedBox(height: 12),
          if (helpers.isEmpty)
            const EmptyState(
              compact: true,
              emoji: '👨‍👩‍👧',
              title: 'এখনো কেউ যুক্ত নেই',
              message: 'ছেলে, মেয়ে, স্বামী বা বিশ্বস্ত কাউকে যোগ করুন।',
            ),
          for (final h in helpers)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                onTap: () => _edit(context, ref, h),
                child: Row(
                  children: [
                    AppAvatar(url: '', name: h.name, size: 48),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(h.name, style: t.titleSmall),
                          Text(Bn.digits(h.phone), style: t.bodySmall),
                          Text(h.rights.map((r) => r.label).join(', '),
                              style: t.bodySmall),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'কল করুন',
                      onPressed: () => openDialer(context, h.name, h.phone),
                      icon: const Icon(Icons.call_outlined,
                          color: AppColors.primary),
                    ),
                    IconButton(
                      tooltip: 'সরান',
                      onPressed: () async {
                        final ok = await showConfirmDialog(context,
                            title: 'সরাবেন?',
                            message: '${h.name} আর সাহায্যকারী থাকবেন না।',
                            destructive: true);
                        if (ok) {
                          await ref
                              .read(familyHelpersProvider.notifier)
                              .remove(h.phone);
                        }
                      },
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.error),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          AppButton(
              label: 'সাহায্যকারী যোগ করুন',
              icon: Icons.person_add_alt_rounded,
              onPressed: () => _edit(context, ref)),
        ],
      ),
    );
  }
}

class _HelperForm extends StatefulWidget {
  const _HelperForm({this.old});
  final FamilyHelper? old;

  @override
  State<_HelperForm> createState() => _HelperFormState();
}

class _HelperFormState extends State<_HelperForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.old?.name);
  late final _phone =
      TextEditingController(text: Bn.digits(widget.old?.phone ?? ''));
  late final Set<HelperRight> _rights = {
    ...widget.old?.rights ?? {HelperRight.orders}
  };

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('সাহায্যকারী', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'নাম'),
                validator: (v) => Validators.required(v, 'নাম'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'মোবাইল নম্বর'),
                validator: Validators.phone,
              ),
              const SizedBox(height: 8),
              for (final r in HelperRight.values)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(r.label),
                  value: _rights.contains(r),
                  onChanged: (v) => setState(
                      () => v == true ? _rights.add(r) : _rights.remove(r)),
                ),
              const SizedBox(height: 8),
              AppButton(
                label: 'সংরক্ষণ করুন',
                onPressed: _rights.isEmpty
                    ? null
                    : () {
                        if (!_form.currentState!.validate()) return;
                        Navigator.pop(
                            context,
                            FamilyHelper(
                                name: _name.text.trim(),
                                phone: Validators.normalizePhone(_phone.text),
                                rights: _rights));
                      },
              ),
            ],
          ),
        ),
      );
}
