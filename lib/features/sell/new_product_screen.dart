import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_failure.dart';
import '../../core/services/image_picker_service.dart';
import '../../core/services/speech_output.dart';
import '../../core/storage/local_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/category_visuals.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/voice_input.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/category.dart';
import '../../data/models/location_info.dart';
import '../../data/models/product.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';
import '../location/location_controller.dart';
import '../location/widgets/location_picker_sheet.dart';
import '../notifications/notifications_controller.dart';
import '../products/products_controller.dart';
import 'listing_help.dart';
import 'sell_draft.dart';
import 'spoken_product.dart';
import 'widgets/image_picker_grid.dart';

/// The one place to put something up for sale: photos, then say or type it,
/// then check what the app filled in and publish.
class NewProductScreen extends ConsumerStatefulWidget {
  const NewProductScreen(
      {super.key, this.startVoice = false, this.startPhoto = false});
  final bool startVoice;
  final bool startPhoto;

  @override
  ConsumerState<NewProductScreen> createState() => _NewProductScreenState();
}

class _NewProductScreenState extends ConsumerState<NewProductScreen> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _quantity = TextEditingController();
  final _customUnit = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  late final SpeechOutput _voice;
  late final LocalStorage _storage;
  late final AppLifecycleListener _lifecycle;

  List<String> _images = [];
  String _unit = AppConstants.units.first;
  String? _category;
  bool _categoryPicked = false;
  bool _choosingCategory = false;
  String? _subcategory;
  List<String> _traits = [];

  /// The seller wrote the description; the app leaves it alone.
  bool _ownDescription = false;
  LocationInfo? _place;
  bool _more = false;
  bool _saving = false;
  bool _published = false;

  String get _unitName {
    final own = _customUnit.text.trim();
    return _unit == AppConstants.otherUnit && own.isNotEmpty ? own : _unit;
  }

  LocationInfo? get _location =>
      _place ?? ref.read(locationControllerProvider).location;

  @override
  void initState() {
    super.initState();
    _voice = ref.read(speechOutputProvider);
    _storage = ref.read(localStorageProvider);
    _phone.text = Bn.digits(ref.read(authControllerProvider)?.phone ?? '');
    final restored = _restore();
    for (final c in [_name, _price, _quantity, _customUnit]) {
      c.addListener(_changed);
    }
    _suggest();
    _lifecycle = AppLifecycleListener(onHide: _saveDraft);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (restored) {
        showAppSnack(context, 'আগে যা দিয়েছিলেন, তা ফিরিয়ে আনা হয়েছে');
      }
      if (widget.startVoice) _listen();
      if (widget.startPhoto) _camera();
    });
  }

  @override
  void dispose() {
    _saveDraft();
    _lifecycle.dispose();
    _voice.stop();
    for (final c in [
      _name, _price, _quantity, _customUnit, _description, _phone, //
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ---- draft ---------------------------------------------------------------
  bool _restore() {
    final raw = _storage.getJson(LocalStorage.kSellDraft);
    if (raw is! Map) return false;
    final d = SellDraft.fromJson(Map<String, dynamic>.from(raw));
    if (d.isEmpty) return false;
    _name.text = d.name;
    _price.text = d.price;
    _quantity.text = d.quantity;
    _customUnit.text = d.customUnit;
    if (AppConstants.units.contains(d.unit)) _unit = d.unit;
    _images = [...d.images];
    _categoryPicked = d.categoryId != null;
    _category = d.categoryId ?? guessCategory(d.name);
    _subcategory = d.subcategory;
    _traits = [...d.traits];
    if (d.description case final text?) {
      _description.text = text;
      _ownDescription = true;
    }
    if (d.phone.isNotEmpty) _phone.text = d.phone;
    _place = d.place;
    return true;
  }

  SellDraft _draft() => SellDraft(
        name: _name.text,
        categoryId: _categoryPicked ? _category : null,
        subcategory: _subcategory,
        description: _ownDescription ? _description.text : null,
        traits: _traits,
        price: _price.text,
        quantity: _quantity.text,
        unit: _unit,
        customUnit: _customUnit.text,
        images: _images,
        phone: _phone.text,
        place: _place,
      );

  Future<void> _saveDraft() {
    if (_published) return Future.value();
    final d = _draft();
    return d.isEmpty
        ? _storage.remove(LocalStorage.kSellDraft)
        : _storage.setJson(LocalStorage.kSellDraft, d.toJson());
  }

  Future<void> _startOver() async {
    final ok = await showConfirmDialog(
      context,
      title: 'নতুন করে শুরু করবেন?',
      message: 'এখানে দেওয়া ছবি ও লেখা মুছে যাবে।',
      confirmLabel: 'মুছে দিন',
      destructive: true,
      icon: Icons.delete_sweep_outlined,
    );
    if (!ok || !mounted) return;
    for (final c in [_name, _price, _quantity, _customUnit, _description]) {
      c.clear();
    }
    setState(() {
      _images = [];
      _unit = AppConstants.units.first;
      _category = _subcategory = null;
      _categoryPicked = _choosingCategory = _ownDescription = false;
      _traits = [];
      _place = null;
    });
    await _storage.remove(LocalStorage.kSellDraft);
  }

  // ---- filling in ----------------------------------------------------------
  void _changed() {
    if (!mounted) return;
    setState(() {
      if (!_categoryPicked) _setCategory(guessCategory(_name.text));
      _suggest();
    });
  }

  void _setCategory(String? id) {
    if (id == _category) return;
    _category = id;
    _subcategory = null;
    final fits = traitsFor(id);
    _traits = _traits.where(fits.contains).toList();
  }

  void _suggest() {
    if (_ownDescription) return;
    final place = _location;
    _description.text = suggestDescription(
      name: _name.text,
      unit: _unitName,
      place: place == null ? '' : place.shortLabel,
      traits: _traits,
    );
  }

  void _error(Object e) {
    if (mounted) {
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  /// Android may close the app while the camera is open, so the draft is
  /// saved first and the splash screen collects the photo afterwards.
  Future<void> _addPhotos(Future<List<String>> Function() pick) async {
    await _saveDraft();
    await _storage.setBool(LocalStorage.kSellPhotoPending, true);
    try {
      final picked = await pick();
      if (picked.isNotEmpty && mounted) {
        setState(() => _images =
            [..._images, ...picked].take(AppConstants.maxPhotos).toList());
        await _saveDraft();
      }
    } catch (e) {
      _error(e);
    } finally {
      await _storage.setBool(LocalStorage.kSellPhotoPending, false);
    }
  }

  Future<void> _camera() async {
    if (_images.length >= AppConstants.maxPhotos) return;
    final picker = ref.read(imagePickerServiceProvider);
    await _addPhotos(() async => [?await picker.pickOne(camera: true)]);
  }

  Future<void> _gallery() {
    final picker = ref.read(imagePickerServiceProvider);
    return _addPhotos(() => picker.pickFromGallery(
        limit: AppConstants.maxPhotos - _images.length));
  }

  Future<void> _listen() async {
    await _voice.stop();
    if (!mounted) return;
    final said = await showVoiceInput(context,
        hint: 'যেমন: "আমার ২০টি ডিম আছে, প্রতিটি ১২ টাকা"');
    if (said == null || said.isEmpty || !mounted) return;
    final p = parseSpokenProduct(said);
    if (p.unit != null) _unit = p.unit!;
    if (p.name.isNotEmpty) _name.text = p.name;
    if (p.price != null) _price.text = Bn.plain(p.price!);
    if (p.quantity != null) _quantity.text = Bn.plain(p.quantity!);
    _changed();
    _readBack(quiet: true);
  }

  /// Says what will be published, so it can be checked without reading.
  Future<void> _readBack({bool quiet = false}) async {
    final name = _name.text.trim();
    final quantity = _quantity.text.trim();
    final price = _price.text.trim();
    final missing = [
      if (name.isEmpty) 'নাম',
      if (quantity.isEmpty) 'পরিমাণ',
      if (price.isEmpty) 'দাম',
    ];
    final text = [
      if (name.isNotEmpty) '$name।',
      if (quantity.isNotEmpty) 'পরিমাণ $quantity $_unitName।',
      if (price.isNotEmpty) 'দাম প্রতি $_unitName $price টাকা।',
      if (missing.isNotEmpty) '${missing.join(', ')} এখনো বলা হয়নি।',
    ].join(' ');
    try {
      await _voice.speak(text);
    } catch (e) {
      if (!quiet) _error(e);
    }
  }

  Future<void> _pickPlace() async {
    final info = await showLocationPicker(context,
        applyToApp: false, initial: _location, title: 'পণ্যটি কোথায় আছে?');
    if (info == null || !mounted) return;
    setState(() {
      _place = info;
      _suggest();
    });
  }

  // ---- publish -------------------------------------------------------------
  Future<void> _publish() async {
    final name = _name.text.trim();
    final price = Bn.parseNumber(_price.text);
    final quantity = Bn.parseNumber(_quantity.text);
    final phoneProblem = Validators.phone(_phone.text);
    bool bad(double? v) => v == null || !v.isFinite || v <= 0;
    final problem = name.isEmpty
        ? 'পণ্যের নাম বলুন বা লিখুন'
        : bad(quantity)
            ? 'কতটুকু আছে বলুন বা লিখুন'
            : _unit == AppConstants.otherUnit && _customUnit.text.trim().isEmpty
                ? 'মাপের নাম লিখুন'
                : bad(price)
                    ? 'দাম বলুন বা লিখুন'
                    : _category == null
                        ? 'পণ্যের ধরন বেছে নিন'
                        : phoneProblem;
    if (problem != null) {
      if (problem == phoneProblem) setState(() => _more = true);
      showAppSnack(context, problem, kind: SnackKind.error);
      return;
    }
    if (_location == null) {
      await _pickPlace();
      if (!mounted) return;
    }
    final loc = _location;
    if (loc == null) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final user = ref.read(authControllerProvider);
    try {
      final saved =
          await ref.read(productsControllerProvider.notifier).publish(Product(
                id: 'p${DateTime.now().millisecondsSinceEpoch}',
                name: name,
                description: _description.text.trim(),
                price: price!,
                unit: _unitName,
                categoryId: _category!,
                subcategory: _subcategory,
                images: _images,
                sellerId: AppConstants.currentUserId,
                sellerName: user?.name ?? 'বিক্রেতা',
                sellerPhone: Validators.normalizePhone(_phone.text),
                quantity: quantity!,
                latitude: loc.latitude,
                longitude: loc.longitude,
                isApproximateLocation: loc.isApproximate,
                division: loc.division ?? '',
                district: loc.district ?? '',
                upazila: loc.upazila ?? '',
                union: loc.union,
                area: loc.area ?? '',
                createdAt: DateTime.now(),
              ));
      _published = true;
      await _storage.remove(LocalStorage.kSellDraft);
      await ref.read(notificationsControllerProvider.notifier).push(
            title: 'পণ্য প্রকাশিত',
            body: '"${saved.name}" এখন বিক্রির তালিকায় আছে।',
            type: NotificationType.product,
            route: '/product/${saved.id}',
          );
      if (!mounted) return;
      showAppSnack(context, '"${saved.name}" বিক্রির জন্য দেওয়া হয়েছে',
          kind: SnackKind.success);
      context.pushReplacement('/my-products');
    } catch (e) {
      _error(e);
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---- UI ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    ref.listen(locationControllerProvider.select((s) => s.location),
        (_, _) => setState(_suggest));
    final cats =
        ref.watch(categoriesProvider).asData?.value ?? const <Category>[];
    final category = cats.where((c) => c.id == _category).firstOrNull;
    final others = ref.watch(buyableProductsProvider).asData?.value ?? const [];
    final hint = priceHint(others,
        name: _name.text, unit: _unitName, categoryId: _category);
    final t = Theme.of(context).textTheme;
    const numeric = TextInputType.numberWithOptions(decimal: true);
    return Scaffold(
      appBar: AppBar(
        title: const Text('পণ্য বিক্রি করুন'),
        actions: [
          IconButton(
            tooltip: 'পড়ে শোনান',
            onPressed: _readBack,
            icon: const Icon(Icons.volume_up_rounded, color: AppColors.primary),
          ),
          if (!_draft().isEmpty)
            IconButton(
              tooltip: 'নতুন করে শুরু করুন',
              onPressed: _startOver,
              icon: const Icon(Icons.restart_alt_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const _StepTitle(1, 'ছবি দিন', 'ছবি থাকলে ক্রেতা ভরসা পান'),
          ImagePickerGrid(
            images: _images,
            onAddCamera: _camera,
            onAddGallery: _gallery,
            onRemove: (i) =>
                setState(() => _images = [..._images]..removeAt(i)),
          ),
          const SizedBox(height: 20),
          const _StepTitle(2, 'বলুন বা লিখুন', null),
          _SpeakButton(onTap: _listen),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            style: t.titleLarge,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'কী বিক্রি করবেন?'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _quantity,
                  inputFormatters: const [BnDigitsFormatter()],
                  keyboardType: numeric,
                  style: t.titleLarge,
                  decoration: const InputDecoration(labelText: 'কতটুকু আছে?'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey(_unit),
                  initialValue: _unit,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'মাপ'),
                  items: [
                    for (final u in AppConstants.units)
                      DropdownMenuItem(value: u, child: Text(u)),
                  ],
                  onChanged: (v) {
                    _unit = v ?? _unit;
                    _changed();
                  },
                ),
              ),
            ],
          ),
          if (_unit == AppConstants.otherUnit) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _customUnit,
              decoration: const InputDecoration(
                  labelText: 'মাপের নাম লিখুন', hintText: 'যেমন: ঝুড়ি, সেট'),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _price,
            inputFormatters: const [BnDigitsFormatter()],
            keyboardType: numeric,
            style: t.titleLarge,
            decoration: InputDecoration(
                labelText: 'প্রতি $_unitName কত টাকা?', prefixText: '৳ '),
          ),
          if (hint != null)
            _PriceHintCard(
              hint: hint,
              unit: _unitName,
              onUse: () => _price.text = Bn.plain(hint.middle),
            ),
          const SizedBox(height: 22),
          const _StepTitle(3, 'দেখে নিন', 'ভুল থাকলে এখানেই ঠিক করুন'),
          if (!_choosingCategory &&
              (category != null || _name.text.trim().isEmpty))
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: category == null
                    ? const Icon(Icons.category_outlined,
                        color: AppColors.primary)
                    : Text(emojiFor(category.iconKey),
                        style: const TextStyle(fontSize: 26)),
                title: Text(category?.name ?? 'পণ্যের ধরন'),
                subtitle: Text(category == null
                    ? 'নাম দিলে নিজে বসবে'
                    : 'পণ্যের ধরন'),
                trailing: TextButton(
                  onPressed: () => setState(() => _choosingCategory = true),
                  child: Text(category == null ? 'বেছে নিন' : 'বদলান'),
                ),
              ),
            )
          else ...[
            Text('পণ্যের ধরন বেছে নিন', style: t.titleSmall),
            const SizedBox(height: 8),
            _CategoryGrid(
              categories: cats,
              selected: _category,
              onPick: (id) => setState(() {
                _setCategory(id);
                _categoryPicked = true;
                _choosingCategory = false;
                _suggest();
              }),
            ),
          ],
          const SizedBox(height: 14),
          if (!_ownDescription && _category != null) ...[
            Text('যেগুলো সত্যি, সেগুলো চাপুন', style: t.titleSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final trait in traitsFor(_category))
                  FilterChip(
                    label: Text(trait),
                    selected: _traits.contains(trait),
                    onSelected: (on) => setState(() {
                      _traits = on
                          ? [..._traits, trait]
                          : _traits.where((x) => x != trait).toList();
                      _suggest();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          TextField(
            controller: _description,
            minLines: 3,
            maxLines: 6,
            maxLength: 600,
            onChanged: (_) => setState(() => _ownDescription = true),
            decoration: InputDecoration(
              labelText: 'পণ্যের বিবরণ',
              helperText: _ownDescription
                  ? null
                  : 'নাম দিলে বিবরণ নিজে লেখা হবে, চাইলে বদলান',
              helperMaxLines: 2,
              counterText: '',
              alignLabelWithHint: true,
              suffixIcon: VoiceInputButton(
                dictation: true,
                tooltip: 'বলে লিখুন',
                onText: (text) => setState(() {
                  appendSpoken(_description, text);
                  _ownDescription = true;
                }),
              ),
            ),
          ),
          if (_ownDescription)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() {
                  _ownDescription = false;
                  _suggest();
                }),
                icon: const Icon(Icons.auto_fix_high_rounded),
                label: const Text('বিবরণ আবার লিখে দিন'),
              ),
            ),
          const SizedBox(height: 8),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.location_on_outlined,
                  color: AppColors.primary),
              title: Text(_location?.shortLabel ?? 'এলাকা দেওয়া হয়নি'),
              subtitle: const Text('পণ্যটি যেখানে আছে'),
              trailing: TextButton(
                  onPressed: _pickPlace,
                  child: Text(_location == null ? 'দিন' : 'বদলান')),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _more = !_more),
              icon: Icon(_more
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded),
              label: const Text('আরও তথ্য'),
            ),
          ),
          if (_more) ...[
            const SizedBox(height: 8),
            if (category != null && category.subcategories.isNotEmpty) ...[
              DropdownButtonFormField<String?>(
                key: ValueKey('sub-$_category'),
                initialValue: category.subcategories.contains(_subcategory)
                    ? _subcategory
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'উপ-ধরন (ঐচ্ছিক)'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('কোনোটি নয়')),
                  for (final s in category.subcategories)
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => setState(() => _subcategory = v),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _phone,
              inputFormatters: const [BnDigitsFormatter()],
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'ক্রেতা যে নম্বরে কল করবেন',
                prefixIcon: Icon(Icons.phone_rounded),
              ),
            ),
          ],
          const SizedBox(height: 20),
          AppButton(
              label: 'প্রকাশ করুন',
              icon: Icons.check_rounded,
              loading: _saving,
              onPressed: _publish),
        ],
      ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle(this.number, this.title, this.note);
  final int number;
  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.primary,
            child: Text(Bn.digits(number),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleMedium),
                if (note != null) Text(note!, style: t.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeakButton extends StatelessWidget {
  const _SpeakButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(Radii.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white,
                child:
                    Icon(Icons.mic_rounded, size: 32, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('চাপ দিয়ে বলুন',
                        style: t.titleLarge?.copyWith(color: Colors.white)),
                    Text('"আমার ২০টি ডিম আছে, প্রতিটি ১২ টাকা"',
                        style: t.bodyMedium?.copyWith(color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceHintCard extends StatelessWidget {
  const _PriceHintCard(
      {required this.hint, required this.unit, required this.onUse});
  final PriceHint hint;
  final String unit;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final range = hint.low == hint.high
        ? Bn.currency(hint.low)
        : '${Bn.currency(hint.low)} থেকে ${Bn.currency(hint.high)}';
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('অ্যাপে ${Bn.digits(hint.count)}টি এমন পণ্যের দাম প্রতি $unit $range',
              style: t.titleSmall),
          Text('এগুলো বিক্রেতাদের চাওয়া দাম, সরকারি দর নয়', style: t.bodySmall),
          TextButton(
            onPressed: onUse,
            child: Text('${Bn.currency(hint.middle)} বসান'),
          ),
        ],
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid(
      {required this.categories, required this.selected, required this.onPick});
  final List<Category> categories;
  final String? selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return GridView.builder(
      shrinkWrap: true,
      primary: false,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 120,
        mainAxisExtent: 76 + 36 * scale,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: categories.length,
      itemBuilder: (_, i) {
        final c = categories[i];
        final on = c.id == selected;
        return Semantics(
          selected: on,
          button: true,
          child: Material(
            color: on ? AppColors.primaryLight : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.lg),
              side: BorderSide(
                  color: on ? AppColors.primary : AppColors.border,
                  width: on ? 2.5 : 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onPick(c.id),
              child: Column(
                children: [
                  AppImage(c.imageUrl ?? '',
                      height: 68,
                      width: double.infinity,
                      fallbackEmoji: emojiFor(c.iconKey)),
                  Expanded(
                    child: Center(
                      child: Text(c.name,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSmall
                              ?.copyWith(fontSize: 12, height: 1.2)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
