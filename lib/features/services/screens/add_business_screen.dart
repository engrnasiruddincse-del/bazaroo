import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/image_picker_service.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/leave_guard.dart';
import '../../../core/widgets/states.dart';
import '../../../core/widgets/voice_input.dart';
import '../../../data/models/location_info.dart';
import '../../../data/models/service.dart';
import '../../authentication/auth_controller.dart';
import '../../location/location_controller.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../../sell/spoken_product.dart';
import '../../sell/widgets/image_picker_grid.dart';
import '../services_controller.dart';

class _Line {
  _Line([Offering? o])
      : id = o?.id,
        name = TextEditingController(text: o?.name),
        price = TextEditingController(
            text: o == null ? null : Bn.plain(o.price)),
        unit = TextEditingController(text: o?.unit);

  /// Null for a line that has not been saved yet.
  final String? id;
  final TextEditingController name, price, unit;

  bool get isEmpty =>
      name.text.trim().isEmpty && price.text.trim().isEmpty;

  void dispose() {
    name.dispose();
    price.dispose();
    unit.dispose();
  }
}

/// Changes one of the user's own businesses.
class EditBusinessScreen extends ConsumerWidget {
  const EditBusinessScreen({super.key, required this.businessId});
  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref
        .watch(myBusinessesProvider)
        .where((b) => b.id == businessId)
        .firstOrNull;
    if (b != null) return AddBusinessScreen(business: b);
    return Scaffold(
      appBar: AppBar(),
      body: ref.watch(businessesControllerProvider).isLoading
          ? const LoadingView()
          : const EmptyState(emoji: '🏪', title: 'ব্যবসাটি পাওয়া যায়নি'),
    );
  }
}

/// Registers a service provider, parlour or shop, or changes [business].
class AddBusinessScreen extends ConsumerStatefulWidget {
  const AddBusinessScreen({super.key, this.categoryId, this.business});
  final String? categoryId;
  final Business? business;

  @override
  ConsumerState<AddBusinessScreen> createState() => _AddBusinessScreenState();
}

class _AddBusinessScreenState extends ConsumerState<AddBusinessScreen> {
  static const _maxWorkPhotos = 6;
  final _form = GlobalKey<FormState>();
  late final _old = widget.business;
  late final _name = TextEditingController(text: _old?.name);
  late final _phone = TextEditingController(
      text: Bn.digits(
          _old?.phone ?? ref.read(authControllerProvider)?.phone ?? ''));
  late final _about = TextEditingController(text: _old?.about);
  late final _hours =
      TextEditingController(text: _old?.hours ?? 'সকাল ৯টা – রাত ৮টা');
  late final _fee = TextEditingController(
      text: (_old?.deliveryFee ?? 0) > 0 ? Bn.plain(_old!.deliveryFee) : '');
  late final _lines = [
    for (final o in _old?.offerings ?? const <Offering>[]) _Line(o),
    if (_old == null || _old.offerings.isEmpty) _Line(),
  ];
  late final _team = TextEditingController(
      text: (_old?.teamSize ?? 0) > 0 ? Bn.plain(_old!.teamSize) : '');
  late bool _needsMeals = _old?.needsMeals ?? false;
  late int _leadDays = _old?.leadDays ?? 1;
  late String? _categoryId = _old?.categoryId ?? widget.categoryId;
  late bool _homeService = _old?.homeService ?? true;
  late List<String> _photos = [
    if (_old != null && _old.photo.isNotEmpty) _old.photo,
  ];
  late List<String> _workPhotos = [...?_old?.photos];
  late Materials _materials = _old?.materials ?? Materials.unsaid;

  /// Null until the owner chooses: then building work defaults to yes.
  late bool? _quoteVisit = _old?.quoteVisit;

  /// Chosen here; otherwise the saved place, or the app's place when new.
  LocationInfo? _place;
  bool _saving = false;

  /// The form as it opened, to tell whether anything was changed.
  late final String _start;

  @override
  void initState() {
    super.initState();
    _start = _snapshot();
  }

  String _snapshot() => [
        _name.text, _phone.text, _about.text, _hours.text, _fee.text,
        _team.text, _categoryId, _homeService, _needsMeals, _leadDays,
        _materials, _quoteVisit, _place?.shortLabel, ..._photos,
        ..._workPhotos,
        for (final l in _lines) '${l.name.text}|${l.price.text}|${l.unit.text}',
      ].join('\n');

  @override
  void dispose() {
    for (final c in [_name, _phone, _about, _hours, _fee, _team]) {
      c.dispose();
    }
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _save(ServiceCategory? cat) async {
    if (!_form.currentState!.validate() || cat == null) return;
    final old = _old;
    final loc = _place ??
        (old == null ? ref.read(locationControllerProvider).location : null);
    if (loc == null && old == null) {
      showAppSnack(context, 'আপনার ব্যবসার এলাকা নির্বাচন করুন',
          kind: SnackKind.error);
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now().microsecondsSinceEpoch;
    final id = old?.id ?? 'my$now';
    final area = [loc?.area, loc?.union, loc?.upazila]
        .firstWhere((s) => s != null && s.trim().isNotEmpty, orElse: () => '');
    final business = Business(
      id: id,
      ownerId: AppConstants.currentUserId,
      name: _name.text.trim(),
      categoryId: cat.id,
      kind: cat.kind,
      phone: Validators.normalizePhone(_phone.text),
      area: loc == null ? old!.area : area!,
      district: loc == null ? old!.district : loc.district ?? '',
      latitude: loc == null ? old!.latitude : loc.latitude,
      longitude: loc == null ? old!.longitude : loc.longitude,
      about: _about.text.trim(),
      hours: _hours.text.trim(),
      photo: _photos.firstOrNull ?? '',
      homeService: _homeService,
      deliveryFee: cat.kind == BusinessKind.shop && _homeService
          ? Bn.parseNumber(_fee.text) ?? 0
          : 0,
      teamSize: cat.byDay ? Bn.parseNumber(_team.text)?.toInt() ?? 0 : 0,
      needsMeals: cat.byDay && _needsMeals,
      leadDays: cat.toOrder ? _leadDays : 0,
      photos: cat.kind == BusinessKind.service ? _workPhotos : const [],
      materials: cat.building ? _materials : Materials.unsaid,
      quoteVisit: cat.building && (_quoteVisit ?? true),
      isOpen: old?.isOpen ?? true,
      rating: old?.rating ?? 0,
      reviewCount: old?.reviewCount ?? 0,
      isVerified: old?.isVerified ?? false,
      offerings: [
        for (final (i, l) in _lines.indexed)
          Offering(
            id: l.id ?? '${id}_${now}_$i',
            name: l.name.text.trim(),
            price: Bn.parseNumber(l.price.text)!,
            unit: l.unit.text.trim(),
          ),
      ],
    );
    final controller = ref.read(businessesControllerProvider.notifier);
    try {
      old == null ? await controller.add(business) : await controller.save(business);
      if (!mounted) return;
      showAppSnack(context,
          old == null ? 'আপনার ব্যবসা যোগ হয়েছে' : 'নতুন তথ্য রাখা হয়েছে',
          kind: SnackKind.success);
      if (old != null && context.canPop()) {
        context.pop();
      } else {
        context.pushReplacement('/business/$id');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  Future<void> _pickPhoto({required bool camera}) async {
    try {
      final path =
          await ref.read(imagePickerServiceProvider).pickOne(camera: camera);
      if (path != null && mounted) setState(() => _photos = [path]);
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  Future<void> _addWorkPhotos({required bool camera}) async {
    final room = _maxWorkPhotos - _workPhotos.length;
    if (room <= 0) return;
    try {
      final picker = ref.read(imagePickerServiceProvider);
      final picked = camera
          ? [?await picker.pickOne(camera: true)]
          : await picker.pickFromGallery(limit: room);
      if (picked.isNotEmpty && mounted) {
        setState(() => _workPhotos = [..._workPhotos, ...picked.take(room)]);
      }
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  Future<void> _pickPlace() async {
    final info = await showLocationPicker(context,
        applyToApp: false, initial: _place, title: 'ব্যবসাটি কোথায়?');
    if (info != null && mounted) setState(() => _place = info);
  }

  /// An empty line of the price list, a new one if all are used.
  _Line _freeLine() {
    final free = _lines.where((l) => l.isEmpty).firstOrNull;
    if (free != null) return free;
    final added = _Line();
    _lines.add(added);
    return added;
  }

  /// "মিনিকেট চাল প্রতি কেজি ৭৫ টাকা" fills one line of the price list.
  Future<void> _sayLine(bool isShop) async {
    final said = await showVoiceInput(context,
        hint: isShop
            ? 'যেমন: "মিনিকেট চাল প্রতি কেজি ৭৫ টাকা"'
            : 'যেমন: "চুল কাটা ১০০ টাকা"');
    if (said == null || said.isEmpty || !mounted) return;
    final p = parseSpokenProduct(said);
    setState(() {
      final line = _freeLine();
      line.name.text = p.name;
      if (p.price != null) line.price.text = Bn.plain(p.price!);
      if (p.unit != null) line.unit.text = p.unit!;
    });
    if (p.price == null || p.name.isEmpty) {
      showAppSnack(context,
          p.name.isEmpty ? 'নাম বোঝা যায়নি, লিখে দিন' : 'দাম বোঝা যায়নি, লিখে দিন');
    }
  }

  Widget _mic(TextEditingController c, {bool long = false}) =>
      VoiceInputButton(
        tooltip: 'বলে লিখুন',
        dictation: long,
        onText: (v) => long ? appendSpoken(c, v) : c.text = v,
      );

  @override
  Widget build(BuildContext context) {
    final cats =
        ref.watch(serviceCategoriesProvider).asData?.value ?? const [];
    final cat = cats.where((c) => c.id == _categoryId).firstOrNull;
    final isShop = cat?.kind == BusinessKind.shop;
    final transport = cat?.group == transportGroup;
    final appPlace = ref.watch(locationControllerProvider).location;
    final placeLabel = _place?.shortLabel ??
        (_old == null ? appPlace?.shortLabel : _old.locationLabel);
    final named = {for (final l in _lines) l.name.text.trim()};
    final unused = [
      for (final e in cat?.examples ?? const <(String, String)>[])
        if (!named.contains(e.$1)) e,
    ];
    const bnDigits = [BnDigitsFormatter()];
    final t = Theme.of(context).textTheme;
    const gap = SizedBox(height: 12);

    return LeaveGuard(
      changed: () => !_saving && _snapshot() != _start,
      child: Scaffold(
      appBar: AppBar(title: Text(
              _old == null ? 'সেবা বা দোকান যোগ করুন' : 'দাম ও তথ্য বদলান')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  isShop
                      ? 'দোকানের ছবি (ঐচ্ছিক)'
                      : transport
                          ? 'গাড়ির ছবি (ঐচ্ছিক)'
                          : 'আপনার বা দোকানের ছবি (ঐচ্ছিক)',
                  style: t.titleMedium),
              Text(
                  'এই ছবি সব গ্রাহক দেখবেন। এনআইডি বা কোনো কাগজের ছবি এখানে দেবেন না।',
                  style: t.bodySmall),
              const SizedBox(height: 8),
              ImagePickerGrid(
                images: _photos,
                max: 1,
                onAddCamera: () => _pickPhoto(camera: true),
                onAddGallery: () => _pickPhoto(camera: false),
                onRemove: (_) => setState(() => _photos = []),
              ),
              gap,
              DropdownButtonFormField<String>(
                // Categories may arrive after the page opens.
                key: ValueKey(cats.length),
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
                decoration: InputDecoration(
                    labelText: 'ব্যবসা বা দোকানের নাম',
                    suffixIcon: _mic(_name)),
                validator: (v) => Validators.required(v, 'নাম'),
              ),
              gap,
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                inputFormatters: bnDigits,
                decoration: const InputDecoration(labelText: 'মোবাইল নম্বর'),
                validator: Validators.phone,
              ),
              gap,
              OutlinedButton.icon(
                onPressed: _pickPlace,
                icon: const Icon(Icons.location_on_outlined),
                label: Text(placeLabel ?? 'এলাকা নির্বাচন করুন',
                    overflow: TextOverflow.ellipsis),
              ),
              gap,
              TextFormField(
                controller: _about,
                maxLines: 3,
                decoration: InputDecoration(
                    labelText: 'ব্যবসা সম্পর্কে লিখুন (ঐচ্ছিক)',
                    suffixIcon: _mic(_about, long: true)),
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
                    Text(isShop
                        ? 'হোম ডেলিভারি দিই'
                        : transport
                            ? 'ডাকলে যাত্রী বা মালের কাছে যাই'
                            : cat?.byDay ?? false
                                ? 'কাজের জায়গায় যাই'
                                : 'গ্রাহকের বাসায় যাই'),
              ),
              if (isShop && _homeService)
                TextFormField(
                  controller: _fee,
                  inputFormatters: bnDigits,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'ডেলিভারি চার্জ (টাকা)', hintText: '০'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final n = Bn.parseNumber(v);
                    return n == null || n < 0 ? 'সঠিক সংখ্যা লিখুন' : null;
                  },
                ),
              if (cat?.byDay ?? false) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _needsMeals,
                  onChanged: (v) => setState(() => _needsMeals = v),
                  title: const Text('খাবার গ্রাহক দেবেন'),
                ),
                TextFormField(
                  controller: _team,
                  inputFormatters: bnDigits,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'একসাথে কত জন যেতে পারেন? (ঐচ্ছিক)'),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? null
                      : Validators.positiveNumber(v, 'সংখ্যা'),
                ),
              ],
              if (cat?.building ?? false) ...[
                gap,
                Text('মালামাল কে কিনবেন?', style: t.titleSmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final (m, label) in const [
                      (Materials.labourOnly, 'শুধু মজুরি নিই'),
                      (Materials.withMaterials, 'মালামাল সহ করি'),
                      (Materials.either, 'দুইভাবেই করি'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _materials == m,
                        onSelected: (_) => setState(() => _materials = m),
                      ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _quoteVisit ?? true,
                  onChanged: (v) => setState(() => _quoteVisit = v),
                  title: const Text('কাজ দেখে দাম বলি'),
                  subtitle: const Text(
                      'গ্রাহক "দেখে দাম বলুন" চাপলে আপনি গিয়ে মেপে দাম পাঠাবেন'),
                ),
              ],
              if (cat?.toOrder ?? false) ...[
                gap,
                Text('কত দিন আগে অর্ডার দিতে হবে?', style: t.titleSmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final d in {0, 1, 2, 3, 7, 15, _leadDays})
                      ChoiceChip(
                        label: Text(d == 0 ? 'সাথে সাথে' : '${Bn.digits(d)} দিন'),
                        selected: _leadDays == d,
                        onSelected: (_) => setState(() => _leadDays = d),
                      ),
                  ],
                ),
              ],
              if (cat != null && !isShop) ...[
                const SizedBox(height: 18),
                Text(transport ? 'গাড়ির আরও ছবি (ঐচ্ছিক)' : 'আগের কাজের ছবি (ঐচ্ছিক)',
                    style: t.titleMedium),
                Text(
                    transport
                        ? 'ভেতর ও বাইরের ছবি দেখলে যাত্রী বেশি ভরসা পান'
                        : 'ভালো কাজের ছবি দেখলে গ্রাহক বেশি ভরসা পান',
                    style: t.bodySmall),
                const SizedBox(height: 8),
                ImagePickerGrid(
                  images: _workPhotos,
                  max: _maxWorkPhotos,
                  hasCover: false,
                  onAddCamera: () => _addWorkPhotos(camera: true),
                  onAddGallery: () => _addWorkPhotos(camera: false),
                  onRemove: (i) => setState(
                      () => _workPhotos = [..._workPhotos]..removeAt(i)),
                ),
              ],
              const SizedBox(height: 18),
              Text(isShop ? 'পণ্য ও দাম' : 'সেবা ও দাম', style: t.titleMedium),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _sayLine(isShop),
                icon: const Icon(Icons.mic_rounded),
                label: const Text('নাম ও দাম বলে দিন'),
              ),
              if (unused.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text('চাপ দিয়ে বেছে নিন, তারপর শুধু দাম দিন',
                    style: t.bodySmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final (name, unit) in unused)
                      ActionChip(
                        avatar: const Icon(Icons.add_rounded, size: 18),
                        label: Text(name),
                        onPressed: () => setState(() {
                          final line = _freeLine();
                          line.name.text = name;
                          line.unit.text = unit;
                        }),
                      ),
                  ],
                ),
              ],
              for (final l in _lines) ...[
                const SizedBox(height: 10),
                SurfaceCard(
                  key: ObjectKey(l),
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
                              inputFormatters: bnDigits,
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
                              decoration: InputDecoration(
                                  labelText: 'একক', hintText: isShop ? 'কেজি, পিস' : 'জন, দিন, বিঘা'),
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
                label: _old == null ? 'ব্যবসা প্রকাশ করুন' : 'রেখে দিন',
                icon: Icons.storefront_rounded,
                loading: _saving,
                onPressed: () => _save(cat),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
