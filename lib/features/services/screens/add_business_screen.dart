import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/service.dart';
import '../../authentication/auth_controller.dart';
import '../../location/location_controller.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../services_controller.dart';

class _Line {
  final name = TextEditingController();
  final price = TextEditingController();
  final unit = TextEditingController();

  void dispose() {
    name.dispose();
    price.dispose();
    unit.dispose();
  }
}

/// Registers a service provider, parlour or shop.
class AddBusinessScreen extends ConsumerStatefulWidget {
  const AddBusinessScreen({super.key, this.categoryId});
  final String? categoryId;

  @override
  ConsumerState<AddBusinessScreen> createState() => _AddBusinessScreenState();
}

class _AddBusinessScreenState extends ConsumerState<AddBusinessScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final _phone =
      TextEditingController(text: ref.read(authControllerProvider)?.phone);
  final _about = TextEditingController();
  final _hours = TextEditingController(text: 'সকাল ৯টা – রাত ৮টা');
  final _fee = TextEditingController();
  final _lines = [_Line()];
  late String? _categoryId = widget.categoryId;
  bool _homeService = true;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _about, _hours, _fee]) {
      c.dispose();
    }
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _save(ServiceCategory? cat) async {
    if (!_form.currentState!.validate() || cat == null) return;
    final loc = ref.read(locationControllerProvider).location;
    if (loc == null) {
      showAppSnack(context, 'আপনার ব্যবসার এলাকা নির্বাচন করুন',
          kind: SnackKind.error);
      return;
    }
    setState(() => _saving = true);
    final id = 'my${DateTime.now().microsecondsSinceEpoch}';
    final place = [loc.area, loc.union, loc.upazila]
        .firstWhere((s) => s != null && s.trim().isNotEmpty, orElse: () => '');
    try {
      final saved =
          await ref.read(businessesControllerProvider.notifier).add(Business(
                id: id,
                ownerId: AppConstants.currentUserId,
                name: _name.text.trim(),
                categoryId: cat.id,
                kind: cat.kind,
                phone: Validators.normalizePhone(_phone.text),
                area: place ?? '',
                district: loc.district ?? '',
                latitude: loc.latitude,
                longitude: loc.longitude,
                about: _about.text.trim(),
                hours: _hours.text.trim(),
                homeService: _homeService,
                deliveryFee: cat.kind == BusinessKind.shop && _homeService
                    ? Bn.parseNumber(_fee.text) ?? 0
                    : 0,
                offerings: [
                  for (final (i, l) in _lines.indexed)
                    Offering(
                      id: '${id}_$i',
                      name: l.name.text.trim(),
                      price: Bn.parseNumber(l.price.text)!,
                      unit: l.unit.text.trim(),
                    ),
                ],
              ));
      if (!mounted) return;
      showAppSnack(context, 'আপনার ব্যবসা যোগ হয়েছে',
          kind: SnackKind.success);
      context.pushReplacement('/business/${saved.id}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats =
        ref.watch(serviceCategoriesProvider).asData?.value ?? const [];
    final cat = cats.where((c) => c.id == _categoryId).firstOrNull;
    final isShop = cat?.kind == BusinessKind.shop;
    final loc = ref.watch(locationControllerProvider).location;
    final t = Theme.of(context).textTheme;
    const gap = SizedBox(height: 12);

    return Scaffold(
      appBar: AppBar(title: const Text('সেবা বা দোকান যোগ করুন')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: cat?.id,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'ব্যবসার ধরন'),
                items: [
                  for (final c in cats)
                    DropdownMenuItem(
                        value: c.id,
                        child: Text('${c.emoji}  ${c.name}',
                            overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
                validator: (v) => v == null ? 'ব্যবসার ধরন বেছে নিন' : null,
              ),
              gap,
              TextFormField(
                controller: _name,
                decoration:
                    const InputDecoration(labelText: 'ব্যবসা বা দোকানের নাম'),
                validator: (v) => Validators.required(v, 'নাম'),
              ),
              gap,
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'মোবাইল নম্বর'),
                validator: Validators.phone,
              ),
              gap,
              OutlinedButton.icon(
                onPressed: () => showLocationPicker(context),
                icon: const Icon(Icons.location_on_outlined),
                label: Text(loc?.shortLabel ?? 'এলাকা নির্বাচন করুন',
                    overflow: TextOverflow.ellipsis),
              ),
              gap,
              TextFormField(
                controller: _about,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'ব্যবসা সম্পর্কে লিখুন (ঐচ্ছিক)'),
              ),
              gap,
              TextFormField(
                controller: _hours,
                decoration: const InputDecoration(labelText: 'খোলা থাকে'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _homeService,
                onChanged: (v) => setState(() => _homeService = v),
                title:
                    Text(isShop ? 'হোম ডেলিভারি দিই' : 'গ্রাহকের বাসায় যাই'),
              ),
              if (isShop && _homeService)
                TextFormField(
                  controller: _fee,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'ডেলিভারি চার্জ (টাকা)', hintText: '০'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final n = Bn.parseNumber(v);
                    return n == null || n < 0 ? 'সঠিক সংখ্যা লিখুন' : null;
                  },
                ),
              const SizedBox(height: 18),
              Text(isShop ? 'পণ্য ও দাম' : 'সেবা ও দাম', style: t.titleMedium),
              for (final l in _lines) ...[
                const SizedBox(height: 10),
                SurfaceCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: l.name,
                              decoration: InputDecoration(
                                  labelText: isShop ? 'পণ্য' : 'সেবা'),
                              validator: (v) => Validators.required(v, 'নাম'),
                            ),
                          ),
                          if (_lines.length > 1)
                            IconButton(
                              tooltip: 'মুছুন',
                              onPressed: () {
                                setState(() => _lines.remove(l));
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) => l.dispose());
                              },
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: l.price,
                              keyboardType: TextInputType.number,
                              decoration:
                                  const InputDecoration(labelText: 'দাম (টাকা)'),
                              validator: (v) =>
                                  Validators.positiveNumber(v, 'দাম'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: l.unit,
                              decoration: const InputDecoration(
                                  labelText: 'একক', hintText: 'কেজি, প্রতিটি'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              TextButton.icon(
                onPressed: () => setState(() => _lines.add(_Line())),
                icon: const Icon(Icons.add_rounded),
                label: const Text('আরেকটি যোগ করুন'),
              ),
              const SizedBox(height: 8),
              AppButton(
                label: 'ব্যবসা প্রকাশ করুন',
                icon: Icons.storefront_rounded,
                loading: _saving,
                onPressed: () => _save(cat),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
