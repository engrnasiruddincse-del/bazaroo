import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_failure.dart';
import '../../core/services/image_picker_service.dart';
import '../../core/services/location_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/leave_guard.dart';
import '../../core/widgets/category_visuals.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/voice_input.dart';
import '../../data/models/product.dart';
import '../../data/repositories/repository_providers.dart';
import '../location/location_controller.dart';
import '../location/widgets/location_picker_sheet.dart';
import '../products/products_controller.dart';
import 'widgets/image_picker_grid.dart';

/// Every detail of one of the user's own products, for changing it.
/// New products are made on NewProductScreen.
class EditProductScreen extends ConsumerStatefulWidget {
  const EditProductScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends ConsumerState<EditProductScreen> {
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _quantity = TextEditingController();
  final _customUnit = TextEditingController();
  final _area = TextEditingController();
  final _phone = TextEditingController();

  String? _categoryId;
  String? _subcategory;
  String _unit = AppConstants.units.first;
  List<String> _images = [];
  String? _division;
  String? _district;
  String? _upazila;
  String? _union;
  double? _lat;
  double? _lng;
  bool _gps = false;

  bool _gpsLoading = false;
  bool _saving = false;
  int _formVersion = 0; // forces dropdown rebuilds after reset/restore

  Product? _editing;

  /// The form right after it was filled, to tell whether anything changed.
  String? _start;

  String _snapshot() => [
        _name.text, _description.text, _price.text, _quantity.text,
        _customUnit.text, _area.text, _phone.text, _categoryId, _subcategory,
        _unit, _division, _district, _upazila, _union, _lat, _lng, _gps,
        ..._images,
      ].join('\n');

  @override
  void initState() {
    super.initState();
    _price.addListener(_refresh);
    _customUnit.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _init() {
    final p = ref.read(productByIdProvider(widget.productId));
    if (p != null && _editing == null) _fillFromProduct(p);
  }

  void _fillFromProduct(Product p) {
    _editing = p;
    _name.text = p.name;
    _description.text = p.description;
    _price.text = Bn.plain(p.price);
    _quantity.text = Bn.plain(p.quantity);
    _categoryId = p.categoryId;
    _subcategory = p.subcategory;
    if (AppConstants.units.contains(p.unit)) {
      _unit = p.unit;
    } else {
      _unit = AppConstants.otherUnit;
      _customUnit.text = p.unit;
    }
    _images = [...p.images];
    _division = p.division;
    _district = p.district;
    _upazila = p.upazila;
    _union = p.union;
    _area.text = p.area;
    _phone.text = Bn.digits(p.sellerPhone ?? '');
    _lat = p.latitude;
    _lng = p.longitude;
    _gps = !p.isApproximateLocation;
    _start = _snapshot();
    setState(() => _formVersion++);
  }

  @override
  void dispose() {
    for (final c in [
      _name, _description, _price, _quantity, _customUnit, _area, _phone
    ]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  // ---- images --------------------------------------------------------------
  Future<void> _addFromGallery() async {
    try {
      final picked = await ImagePickerService()
          .pickFromGallery(limit: AppConstants.maxPhotos - _images.length);
      if (picked.isNotEmpty) {
        setState(() => _images = [..._images, ...picked].take(AppConstants.maxPhotos).toList());
      }
    } catch (e) {
      if (mounted) showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  Future<void> _addFromCamera() async {
    try {
      final path = await ImagePickerService().pickOne(camera: true);
      if (path != null) setState(() => _images = [..._images, path]);
    } catch (e) {
      if (mounted) showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  // ---- location ------------------------------------------------------------
  Future<void> _useGps() async {
    setState(() => _gpsLoading = true);
    final repo = ref.read(locationRepositoryProvider);
    final (status, info) = await repo.detectCurrentLocation();
    if (!mounted) return;
    setState(() => _gpsLoading = false);
    if (status != GpsStatus.success || info == null) {
      final msg = LocationState(
        status: switch (status) {
          GpsStatus.serviceDisabled => LocationStatus.serviceDisabled,
          GpsStatus.denied => LocationStatus.denied,
          GpsStatus.deniedForever => LocationStatus.deniedForever,
          GpsStatus.timeout => LocationStatus.timeout,
          _ => LocationStatus.unavailable,
        },
      ).errorMessage;
      showAppSnack(context, msg ?? 'অবস্থান পাওয়া যায়নি', kind: SnackKind.error);
      return;
    }
    // Match the geocoded names to the dataset where possible.
    final division = repo.divisions.any((d) => d.name == info.division)
        ? info.division
        : repo.nearestDistrict(info.latitude!, info.longitude!).$1.name;
    final districtOk =
        repo.districtsOf(division).any((d) => d.name == info.district);
    final district = districtOk
        ? info.district
        : repo.nearestDistrict(info.latitude!, info.longitude!).$2.name;
    setState(() {
      _lat = info.latitude;
      _lng = info.longitude;
      _gps = true;
      _division = division;
      _district = district;
      final ups = repo.upazilasOf(district);
      _upazila = ups.any((u) => u.name == info.upazila) ? info.upazila : null;
      _union = null;
      if (_area.text.isEmpty && info.area != null) _area.text = info.area!;
      _formVersion++;
    });
    showAppSnack(context, 'বর্তমান অবস্থান যুক্ত হয়েছে', kind: SnackKind.success);
  }

  void _onManualLocationChanged() {
    // Manual changes drop exact GPS – the district centre is used instead.
    final repo = ref.read(locationRepositoryProvider);
    if (_division == null) return;
    final info = repo.manualLocation(division: _division!, district: _district);
    _lat = info.latitude;
    _lng = info.longitude;
    _gps = false;
  }

  // ---- actions -------------------------------------------------------------
  Future<void> _save() async {
    final editing = _editing;
    if (editing == null) return;
    final valid = _form.currentState!.validate();
    String? extra;
    if (_categoryId == null) extra = 'ক্যাটাগরি নির্বাচন করুন';
    if (_division == null || _district == null) {
      extra ??= 'বিভাগ ও জেলা নির্বাচন করুন';
    }
    if (!valid || extra != null) {
      showAppSnack(context, extra ?? 'লাল চিহ্নিত ঘরগুলো ঠিক করুন',
          kind: SnackKind.error);
      return;
    }
    if (_images.isEmpty) {
      final go = await showConfirmDialog(
        context,
        title: 'ছবি ছাড়া প্রকাশ করবেন?',
        message: 'ছবিসহ পণ্য ক্রেতারা বেশি পছন্দ করেন। তবুও ছবি ছাড়া প্রকাশ করতে চান?',
        confirmLabel: 'হ্যাঁ, প্রকাশ করুন',
        cancelLabel: 'ছবি যোগ করব',
        icon: Icons.image_not_supported_outlined,
      );
      if (!go) return;
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final unit = _unit == AppConstants.otherUnit && _customUnit.text.trim().isNotEmpty
        ? _customUnit.text.trim()
        : _unit;
    if (_lat == null) _onManualLocationChanged();

    try {
      final controller = ref.read(productsControllerProvider.notifier);
        final updated = editing.copyWith(
          name: _name.text.trim(),
          description: _description.text.trim(),
          price: Bn.parseNumber(_price.text),
          quantity: Bn.parseNumber(_quantity.text),
          // It ran out by itself; new stock puts it back on sale.
          status: editing.status == ProductStatus.soldOut &&
                  editing.quantity <= 0
              ? ProductStatus.active
              : null,
          unit: unit,
          categoryId: _categoryId,
          subcategory: _subcategory,
          images: _images,
          division: _division,
          district: _district,
          upazila: _upazila ?? '',
          union: _union,
          area: _area.text.trim(),
          sellerPhone: Validators.normalizePhone(_phone.text),
          latitude: _lat,
          longitude: _lng,
          isApproximateLocation: !_gps,
        );
        await controller.save(updated);
        if (!mounted) return;
        showAppSnack(context, 'পণ্যের তথ্য হালনাগাদ হয়েছে', kind: SnackKind.success);
        context.pop();
    } catch (e) {
      if (mounted) showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---- UI ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider).asData?.value ?? const [];
    final repo = ref.watch(locationRepositoryProvider);
    final selectedCat = cats.where((c) => c.id == _categoryId).firstOrNull;

    if (_editing == null) {
      // Opened before the products finished loading.
      if (ref.watch(productByIdProvider(widget.productId)) case final p?) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _editing == null) _fillFromProduct(p);
        });
      }
    }

    return LeaveGuard(
      changed: () => _start != null && !_saving && _snapshot() != _start,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('পণ্য সম্পাদনা করুন'),
      ),
      body: Form(
        key: _form,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _Step(
                    number: 1,
                    title: 'পণ্যের ছবি',
                    child: ImagePickerGrid(
                      images: _images,
                      onAddGallery: _addFromGallery,
                      onAddCamera: _addFromCamera,
                      onRemove: (i) =>
                          setState(() => _images = [..._images]..removeAt(i)),
                    ),
                  ),
                  _Step(
                    number: 2,
                    title: 'পণ্যের তথ্য',
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'পণ্যের নাম *',
                            hintText: 'যেমন: দেশি টমেটো',
                            suffixIcon: VoiceInputButton(
                              tooltip: 'বলে লিখুন',
                              onText: (v) => _name.text = v,
                            ),
                          ),
                          validator: (v) => Validators.required(v, 'পণ্যের নাম'),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          key: ValueKey('cat-$_formVersion'),
                          initialValue: _categoryId,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'ক্যাটাগরি *'),
                          items: [
                            for (final c in cats)
                              DropdownMenuItem(
                                value: c.id,
                                child: Text('${emojiFor(c.iconKey)}  ${c.name}',
                                    overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          validator: (v) =>
                              v == null ? 'ক্যাটাগরি নির্বাচন করুন' : null,
                          onChanged: (v) => setState(() {
                            _categoryId = v;
                            _subcategory = null;
                            _formVersion++;
                          }),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          key: ValueKey('sub-$_categoryId-$_formVersion'),
                          initialValue: selectedCat?.subcategories
                                      .contains(_subcategory) ==
                                  true
                              ? _subcategory
                              : null,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'উপ-ক্যাটাগরি'),
                          items: [
                            for (final s in selectedCat?.subcategories ?? const <String>[])
                              DropdownMenuItem(value: s, child: Text(s)),
                          ],
                          onChanged: selectedCat == null
                              ? null
                              : (v) => setState(() => _subcategory = v),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _description,
                          maxLines: 4,
                          maxLength: 600,
                          buildCounter: bnCounter,
                          decoration: InputDecoration(
                            suffixIcon: VoiceInputButton(
                              tooltip: 'বলে লিখুন',
                              dictation: true,
                              onText: (v) => appendSpoken(_description, v),
                            ),
                            labelText: 'পণ্যের বিবরণ',
                            hintText: 'পণ্যের মান, জাত, কোথায় উৎপাদিত, ডেলিভারি ইত্যাদি লিখুন',
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Step(
                    number: 3,
                    title: 'দাম ও পরিমাণ',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _price,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9০-৯.]')),
                                  const BnDigitsFormatter(),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'মূল্য *',
                                  prefixText: '৳ ',
                                ),
                                validator: (v) =>
                                    Validators.positiveNumber(v, 'মূল্য'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _quantity,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9০-৯.]')),
                                  const BnDigitsFormatter(),
                                ],
                                decoration: const InputDecoration(
                                    labelText: 'পরিমাণ (মজুদ) *'),
                                validator: (v) =>
                                    Validators.positiveNumber(v, 'পরিমাণ'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text('একক *', style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final u in AppConstants.units)
                              ChoiceChip(
                                label: Text(u),
                                selected: _unit == u,
                                onSelected: (_) => setState(() => _unit = u),
                              ),
                          ],
                        ),
                        if (_unit == AppConstants.otherUnit) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _customUnit,
                            decoration: const InputDecoration(
                              labelText: 'একক লিখুন',
                              hintText: 'যেমন: আঁটি, হালি, জোড়া',
                            ),
                          ),
                        ],
                        if (_price.text.isNotEmpty &&
                            Bn.parseNumber(_price.text) != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            'ক্রেতারা দেখবেন: ${Bn.currency(Bn.parseNumber(_price.text)!)} / '
                            '${_unit == AppConstants.otherUnit && _customUnit.text.isNotEmpty ? _customUnit.text : _unit}',
                            style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _Step(
                    number: 4,
                    title: 'পণ্যের অবস্থান',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _gpsLoading ? null : _useGps,
                          icon: _gpsLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.my_location_rounded),
                          label: Text(_gpsLoading
                              ? 'অবস্থান খোঁজা হচ্ছে...'
                              : 'বর্তমান অবস্থান ব্যবহার করুন'),
                        ),
                        if (_lat != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                _gps
                                    ? Icons.gps_fixed_rounded
                                    : Icons.info_outline_rounded,
                                size: 16,
                                color: _gps ? AppColors.success : AppColors.warning,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _gps
                                      ? 'GPS অবস্থান যুক্ত হয়েছে – কাছের ক্রেতারা সঠিক দূরত্ব দেখবেন'
                                      : 'জেলা সদরের আনুমানিক অবস্থান ব্যবহার হবে',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),
                        _LocationDropdown(
                          key: ValueKey('div-$_formVersion'),
                          label: 'বিভাগ *',
                          value: _division,
                          items: repo.divisions.map((d) => d.name).toList(),
                          onChanged: (v) => setState(() {
                            _division = v;
                            _district = _upazila = _union = null;
                            _onManualLocationChanged();
                            _formVersion++;
                          }),
                        ),
                        const SizedBox(height: 12),
                        _LocationDropdown(
                          key: ValueKey('dis-$_division-$_formVersion'),
                          label: 'জেলা *',
                          value: _district,
                          items: repo.districtsOf(_division).map((d) => d.name).toList(),
                          onChanged: _division == null
                              ? null
                              : (v) => setState(() {
                                    _district = v;
                                    _upazila = _union = null;
                                    _onManualLocationChanged();
                                    _formVersion++;
                                  }),
                        ),
                        const SizedBox(height: 12),
                        _LocationDropdown(
                          key: ValueKey('upa-$_district-$_formVersion'),
                          label: 'উপজেলা',
                          value: _upazila,
                          items: repo.upazilasOf(_district).map((u) => u.name).toList(),
                          onChanged: _district == null
                              ? null
                              : (v) => setState(() {
                                    _upazila = v;
                                    _union = null;
                                    _formVersion++;
                                  }),
                        ),
                        const SizedBox(height: 12),
                        _LocationDropdown(
                          key: ValueKey('uni-$_upazila-$_formVersion'),
                          label: 'ইউনিয়ন',
                          value: _union,
                          items: repo.unionsOf(_district, _upazila),
                          onChanged: repo.unionsOf(_district, _upazila).isEmpty
                              ? null
                              : (v) => setState(() => _union = v),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _area,
                          decoration: const InputDecoration(
                            labelText: 'গ্রাম/এলাকা',
                            hintText: 'যেমন: পূর্ব পাড়া, মিরপুর-১০',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: () async {
                            final info = await showLocationPicker(context,
                                applyToApp: false, title: 'পণ্যের অবস্থান');
                            if (info == null) return;
                            setState(() {
                              _division = info.division;
                              _district = info.district;
                              _upazila = info.upazila;
                              _union = info.union;
                              if (info.area != null) _area.text = info.area!;
                              _lat = info.latitude;
                              _lng = info.longitude;
                              _gps = info.isGps;
                              _formVersion++;
                            });
                          },
                          icon: const Icon(Icons.map_outlined),
                          label: const Text('তালিকা থেকে এলাকা নির্বাচন করুন'),
                        ),
                      ],
                    ),
                  ),
                  _Step(
                    number: 5,
                    title: 'যোগাযোগ',
                    child: TextFormField(
                      controller: _phone,
                      inputFormatters: const [BnDigitsFormatter()],
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'যোগাযোগ নম্বর *',
                        prefixIcon: Icon(Icons.phone_rounded),
                      ),
                      validator: Validators.phone,
                    ),
                  ),
                ],
              ),
            ),
            _ActionBar(
              saving: _saving,
              onSave: _save,
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.saving, required this.onSave});

  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -3)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: AppButton(
            label: 'পরিবর্তন সংরক্ষণ',
            icon: Icons.check_rounded,
            loading: saving,
            onPressed: onSave,
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.child});
  final int number;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                      color: AppColors.primary, shape: BoxShape.circle),
                  child: Text(Bn.digits(number),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 10),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _LocationDropdown extends StatelessWidget {
  const _LocationDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: items.contains(value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final i in items) DropdownMenuItem(value: i, child: Text(i)),
      ],
      onChanged: onChanged,
    );
  }
}
