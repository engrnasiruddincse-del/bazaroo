import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_failure.dart';
import '../../core/services/image_picker_service.dart';
import '../../core/services/location_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/category_visuals.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/product.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';
import '../location/location_controller.dart';
import '../location/widgets/location_picker_sheet.dart';
import '../notifications/notifications_controller.dart';
import '../products/products_controller.dart';
import 'sell_draft.dart';
import 'widgets/image_picker_grid.dart';

/// Simple product publishing form. Modes:
/// * bottom-nav tab (default) – new product, supports drafts;
/// * [standalone] – same, opened from the dashboard with a back button;
/// * [editProductId] – edit an existing product of the current user.
class SellScreen extends ConsumerStatefulWidget {
  const SellScreen({super.key, this.editProductId, this.standalone = false});

  final String? editProductId;
  final bool standalone;

  @override
  ConsumerState<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends ConsumerState<SellScreen> {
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
  bool _publishing = false;
  bool _hasDraft = false;
  int _formVersion = 0; // forces dropdown rebuilds after reset/restore

  Product? _editing;
  bool get _isEdit => widget.editProductId != null;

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
    if (_isEdit) {
      final p = ref.read(productByIdProvider(widget.editProductId!));
      if (p != null) _fillFromProduct(p);
      return;
    }
    _phone.text = Bn.digits(ref.read(authControllerProvider)?.phone ?? '');
    final raw = ref.read(localStorageProvider).getJson(LocalStorage.kSellDraft);
    if (raw is Map) {
      final draft = SellDraft.fromJson(Map<String, dynamic>.from(raw));
      if (!draft.isEmpty) {
        _fillFromDraft(draft);
        _hasDraft = true;
        showAppSnack(context, 'আগের খসড়াটি ফিরিয়ে আনা হয়েছে');
      }
    }
    setState(() {});
  }

  void _fillFromProduct(Product p) {
    _editing = p;
    _name.text = p.name;
    _description.text = p.description;
    _price.text = p.price % 1 == 0 ? p.price.toInt().toString() : '${p.price}';
    _quantity.text =
        p.quantity % 1 == 0 ? p.quantity.toInt().toString() : '${p.quantity}';
    _categoryId = p.categoryId;
    _subcategory = p.subcategory;
    if (AppConstants.units.contains(p.unit)) {
      _unit = p.unit;
    } else {
      _unit = 'অন্যান্য';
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
    setState(() => _formVersion++);
  }

  void _fillFromDraft(SellDraft d) {
    _name.text = d.name;
    _description.text = d.description;
    _price.text = d.price;
    _quantity.text = d.quantity;
    _customUnit.text = d.customUnit;
    _categoryId = d.categoryId;
    _subcategory = d.subcategory;
    _unit = d.unit;
    _images = [...d.images];
    _division = d.division;
    _district = d.district;
    _upazila = d.upazila;
    _union = d.union;
    _area.text = d.area;
    if (d.phone.isNotEmpty) _phone.text = d.phone;
    _lat = d.latitude;
    _lng = d.longitude;
    _gps = d.gpsLocation;
    _formVersion++;
  }

  SellDraft _toDraft() => SellDraft(
        name: _name.text,
        categoryId: _categoryId,
        subcategory: _subcategory,
        description: _description.text,
        price: _price.text,
        quantity: _quantity.text,
        unit: _unit,
        customUnit: _customUnit.text,
        images: _images,
        division: _division,
        district: _district,
        upazila: _upazila,
        union: _union,
        area: _area.text,
        phone: _phone.text,
        latitude: _lat,
        longitude: _lng,
        gpsLocation: _gps,
      );

  void _reset() {
    _form.currentState?.reset();
    for (final c in [_name, _description, _price, _quantity, _customUnit, _area]) {
      c.clear();
    }
    _phone.text = Bn.digits(ref.read(authControllerProvider)?.phone ?? '');
    setState(() {
      _categoryId = null;
      _subcategory = null;
      _unit = AppConstants.units.first;
      _images = [];
      _division = _district = _upazila = _union = null;
      _lat = _lng = null;
      _gps = false;
      _hasDraft = false;
      _formVersion++;
    });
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
          .pickFromGallery(limit: 6 - _images.length);
      if (picked.isNotEmpty) {
        setState(() => _images = [..._images, ...picked].take(6).toList());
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
  Future<void> _saveDraft() async {
    await ref
        .read(localStorageProvider)
        .setJson(LocalStorage.kSellDraft, _toDraft().toJson());
    if (!mounted) return;
    setState(() => _hasDraft = true);
    showAppSnack(context, 'খসড়া সংরক্ষণ হয়েছে। পরে এসে শেষ করতে পারবেন।',
        kind: SnackKind.success);
  }

  Future<void> _publish() async {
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
    setState(() => _publishing = true);

    final user = ref.read(authControllerProvider);
    final unit = _unit == 'অন্যান্য' && _customUnit.text.trim().isNotEmpty
        ? _customUnit.text.trim()
        : _unit;
    if (_lat == null) _onManualLocationChanged();

    try {
      final controller = ref.read(productsControllerProvider.notifier);
      if (_isEdit && _editing != null) {
        final updated = _editing!.copyWith(
          name: _name.text.trim(),
          description: _description.text.trim(),
          price: Bn.parseNumber(_price.text),
          quantity: Bn.parseNumber(_quantity.text),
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
        return;
      }

      final product = Product(
        id: 'p${DateTime.now().millisecondsSinceEpoch}',
        name: _name.text.trim(),
        description: _description.text.trim(),
        price: Bn.parseNumber(_price.text)!,
        unit: unit,
        categoryId: _categoryId!,
        subcategory: _subcategory,
        images: _images,
        sellerId: AppConstants.currentUserId,
        sellerName: user?.name ?? 'বিক্রেতা',
        sellerPhone: Validators.normalizePhone(_phone.text),
        quantity: Bn.parseNumber(_quantity.text)!,
        latitude: _lat,
        longitude: _lng,
        isApproximateLocation: !_gps,
        division: _division!,
        district: _district!,
        upazila: _upazila ?? '',
        union: _union,
        area: _area.text.trim(),
        createdAt: DateTime.now(),
      );
      final saved = await controller.publish(product);
      await ref.read(localStorageProvider).remove(LocalStorage.kSellDraft);
      await ref.read(notificationsControllerProvider.notifier).push(
            title: 'পণ্য প্রকাশিত',
            body: 'আপনার পণ্য প্রকাশ করা হয়েছে। "${saved.name}" এখন সবাই দেখতে পাচ্ছে।',
            type: NotificationType.product,
            route: '/product/${saved.id}',
          );
      if (!mounted) return;
      _reset();
      showAppSnack(context, 'অভিনন্দন! আপনার পণ্য প্রকাশ করা হয়েছে।',
          kind: SnackKind.success);
      await _showSuccess(saved);
    } catch (e) {
      if (mounted) showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _showSuccess(Product p) async {
    final router = GoRouter.of(context);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Text('🎉', style: TextStyle(fontSize: 52)),
        title: const Text('পণ্য প্রকাশ হয়েছে!'),
        content: Text(
          '"${p.name}" এখন হোম পেজে, আপনার পণ্যের তালিকায় এবং কাছের ক্রেতাদের কাছে দেখাচ্ছে।',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (widget.standalone) {
                router.pop();
              }
            },
            child: const Text('আরেকটি পণ্য যোগ করুন'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (widget.standalone) router.pop();
              router.push('/product/${p.id}');
            },
            child: const Text('পণ্যটি দেখুন'),
          ),
        ],
      ),
    );
  }

  // ---- UI ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider).asData?.value ?? const [];
    final repo = ref.watch(locationRepositoryProvider);
    final selectedCat = cats.where((c) => c.id == _categoryId).firstOrNull;
    final showBack = widget.standalone || _isEdit;

    if (_isEdit && _editing == null) {
      final p = ref.watch(productByIdProvider(widget.editProductId!));
      if (p != null && _editing == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _editing == null) _fillFromProduct(p);
        });
      }
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: showBack,
        title: Text(_isEdit ? 'পণ্য সম্পাদনা করুন' : 'পণ্য বিক্রি করুন'),
        actions: [
          if (!_isEdit && (_hasDraft || !_toDraft().isEmpty))
            TextButton(
              onPressed: () async {
                final ok = await showConfirmDialog(
                  context,
                  title: 'ফর্ম খালি করবেন?',
                  message: 'লেখা সব তথ্য ও খসড়া মুছে যাবে।',
                  confirmLabel: 'খালি করুন',
                  destructive: true,
                  icon: Icons.delete_sweep_outlined,
                );
                if (ok) {
                  await ref.read(localStorageProvider).remove(LocalStorage.kSellDraft);
                  _reset();
                }
              },
              child: const Text('নতুন করে শুরু'),
            ),
        ],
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
                  if (!_isEdit)
                    const _Hint(
                      text: 'মাত্র কয়েকটি ধাপে আপনার পণ্য সারা দেশের ক্রেতাদের কাছে পৌঁছে দিন। '
                          '* চিহ্নিত ঘরগুলো অবশ্যই পূরণ করুন।',
                    ),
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
                          decoration: const InputDecoration(
                            labelText: 'পণ্যের নাম *',
                            hintText: 'যেমন: দেশি টমেটো',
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
                          decoration: const InputDecoration(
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
                        if (_unit == 'অন্যান্য') ...[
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
                            '${_unit == 'অন্যান্য' && _customUnit.text.isNotEmpty ? _customUnit.text : _unit}',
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
              isEdit: _isEdit,
              publishing: _publishing,
              onDraft: _saveDraft,
              onPublish: _publish,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.isEdit,
    required this.publishing,
    required this.onDraft,
    required this.onPublish,
  });

  final bool isEdit;
  final bool publishing;
  final VoidCallback onDraft;
  final VoidCallback onPublish;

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
        child: Row(
          children: [
            if (!isEdit) ...[
              Expanded(
                flex: 4,
                child: AppButton(
                  label: 'খসড়া সংরক্ষণ',
                  outlined: true,
                  onPressed: publishing ? null : onDraft,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 5,
              child: AppButton(
                label: isEdit ? 'পরিবর্তন সংরক্ষণ' : 'পণ্য প্রকাশ করুন',
                icon: isEdit ? Icons.check_rounded : Icons.rocket_launch_rounded,
                loading: publishing,
                onPressed: onPublish,
              ),
            ),
          ],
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

class _Hint extends StatelessWidget {
  const _Hint({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('💡', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ],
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
