import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_failure.dart';
import '../../core/services/image_picker_service.dart';
import '../../core/services/speech_output.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/category_visuals.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/voice_input.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/product.dart';
import '../authentication/auth_controller.dart';
import '../location/location_controller.dart';
import '../location/widgets/location_picker_sheet.dart';
import '../notifications/notifications_controller.dart';
import '../products/products_controller.dart';
import 'spoken_product.dart';

/// Sell with a photo and one spoken sentence. Everything heard is shown in
/// large fields to check before publishing.
class QuickSellScreen extends ConsumerStatefulWidget {
  const QuickSellScreen({super.key, this.startVoice = false, this.startPhoto = false});
  final bool startVoice;
  final bool startPhoto;

  @override
  ConsumerState<QuickSellScreen> createState() => _QuickSellScreenState();
}

class _QuickSellScreenState extends ConsumerState<QuickSellScreen> {
  static const _units = [
    'পিস', 'হালি', 'ডজন', 'কেজি', 'গ্রাম', 'লিটার', 'মণ', 'বস্তা', 'আঁটি',
  ];

  final _name = TextEditingController();
  final _price = TextEditingController();
  final _quantity = TextEditingController();
  late final SpeechOutput _voice;
  String _unit = 'কেজি';
  String? _category;
  bool _categoryPicked = false;
  String _image = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _voice = ref.read(speechOutputProvider);
    _name.addListener(_guess);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.startVoice) _listen();
      if (widget.startPhoto) _photo(camera: true);
    });
  }

  @override
  void dispose() {
    _voice.stop();
    _name.dispose();
    _price.dispose();
    _quantity.dispose();
    super.dispose();
  }

  void _guess() {
    if (_categoryPicked) return;
    final c = guessCategory(_name.text);
    if (c != _category) setState(() => _category = c);
  }

  Future<void> _photo({required bool camera}) async {
    try {
      final path = await ImagePickerService().pickOne(camera: camera);
      if (path != null && mounted) setState(() => _image = path);
    } catch (e) {
      _error(e);
    }
  }

  void _error(Object e) {
    if (mounted) {
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  String _plain(double v) => Bn.digits(v % 1 == 0
      ? v.toInt()
      : v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), ''));

  Future<void> _listen() async {
    await _voice.stop();
    if (!mounted) return;
    final said = await showVoiceInput(context,
        hint: 'যেমন: "আমার ২০টি ডিম আছে, প্রতিটি ১২ টাকা"');
    if (said == null || said.isEmpty || !mounted) return;
    final p = parseSpokenProduct(said);
    setState(() {
      if (p.name.isNotEmpty) _name.text = p.name;
      if (p.price != null) _price.text = _plain(p.price!);
      if (p.quantity != null) _quantity.text = _plain(p.quantity!);
      if (p.unit != null) _unit = p.unit!;
    });
    _readBack(quiet: true);
  }

  /// Says what will be published, so it can be checked without reading.
  Future<void> _readBack({bool quiet = false}) async {
    final missing = [
      if (_name.text.trim().isEmpty) 'নাম',
      if (_quantity.text.trim().isEmpty) 'পরিমাণ',
      if (_price.text.trim().isEmpty) 'দাম',
    ];
    final text = [
      if (_name.text.trim().isNotEmpty) '${_name.text.trim()}।',
      if (_quantity.text.trim().isNotEmpty)
        'পরিমাণ ${_quantity.text.trim()} $_unit।',
      if (_price.text.trim().isNotEmpty)
        'দাম প্রতি $_unit ${_price.text.trim()} টাকা।',
      if (missing.isNotEmpty) '${missing.join(', ')} এখনো বলা হয়নি।',
    ].join(' ');
    try {
      await _voice.speak(text);
    } catch (e) {
      if (!quiet) _error(e);
    }
  }

  Future<void> _publish() async {
    final name = _name.text.trim();
    final price = Bn.parseNumber(_price.text);
    final quantity = Bn.parseNumber(_quantity.text);
    bool bad(double? v) => v == null || !v.isFinite || v <= 0;
    final problem = name.isEmpty
        ? 'পণ্যের নাম বলুন বা লিখুন'
        : bad(quantity)
            ? 'কতটুকু আছে বলুন বা লিখুন'
            : bad(price)
                ? 'দাম বলুন বা লিখুন'
                : _category == null
                    ? 'ছবি দেখে পণ্যের ধরন বেছে নিন'
                    : null;
    if (problem != null) {
      showAppSnack(context, problem, kind: SnackKind.error);
      return;
    }
    if (ref.read(locationControllerProvider).location == null) {
      showAppSnack(context, 'আপনার এলাকা নির্বাচন করুন');
      await showLocationPicker(context);
      if (!mounted) return;
    }
    final loc = ref.read(locationControllerProvider).location;
    if (loc == null) return;

    setState(() => _saving = true);
    final user = ref.read(authControllerProvider);
    try {
      final saved =
          await ref.read(productsControllerProvider.notifier).publish(Product(
                id: 'p${DateTime.now().millisecondsSinceEpoch}',
                name: name,
                description: '',
                price: price!,
                unit: _unit,
                categoryId: _category!,
                images: [if (_image.isNotEmpty) _image],
                sellerId: AppConstants.currentUserId,
                sellerName: user?.name ?? 'বিক্রেতা',
                sellerPhone: user?.phone,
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

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider).asData?.value ?? const [];
    final t = Theme.of(context).textTheme;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    const numeric = TextInputType.numberWithOptions(decimal: true);
    return Scaffold(
      appBar: AppBar(
        title: const Text('সহজে বিক্রি করুন'),
        actions: [
          IconButton(
            tooltip: 'পড়ে শোনান',
            onPressed: _readBack,
            icon: const Icon(Icons.volume_up_rounded, color: AppColors.primary),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(Radii.xl),
            child: InkWell(
              borderRadius: BorderRadius.circular(Radii.xl),
              onTap: _listen,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.mic_rounded,
                          size: 34, color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('চাপ দিয়ে বলুন',
                              style:
                                  t.titleLarge?.copyWith(color: Colors.white)),
                          Text('"আমার ২০টি ডিম আছে, প্রতিটি ১২ টাকা"',
                              style: t.bodyMedium
                                  ?.copyWith(color: Colors.white)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (_image.isNotEmpty) ...[
            AppImage(_image,
                height: 190,
                width: double.infinity,
                borderRadius: BorderRadius.circular(Radii.xl)),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: AppButton(
                    label: _image.isEmpty ? 'ছবি তুলুন' : 'আবার তুলুন',
                    icon: Icons.photo_camera_rounded,
                    outlined: true,
                    onPressed: () => _photo(camera: true)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                    label: 'গ্যালারি',
                    icon: Icons.photo_library_outlined,
                    outlined: true,
                    onPressed: () => _photo(camera: false)),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _name,
            style: t.titleLarge,
            decoration: const InputDecoration(labelText: 'কী বিক্রি করবেন?'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _quantity,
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
                    for (final u in _units)
                      DropdownMenuItem(value: u, child: Text(u)),
                  ],
                  onChanged: (v) => setState(() => _unit = v ?? _unit),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _price,
            keyboardType: numeric,
            style: t.titleLarge,
            decoration: InputDecoration(
                labelText: 'প্রতি $_unit কত টাকা?', prefixText: '৳ '),
          ),
          const SizedBox(height: 18),
          Text('ছবি দেখে ধরন বেছে নিন', style: t.titleMedium),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 120,
              mainAxisExtent: 76 + 36 * scale,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: cats.length,
            itemBuilder: (_, i) {
              final c = cats[i];
              final on = c.id == _category;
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
                    onTap: () => setState(() {
                      _category = c.id;
                      _categoryPicked = true;
                    }),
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
          ),
          const SizedBox(height: 20),
          AppButton(
              label: 'বিক্রির জন্য দিন',
              icon: Icons.check_rounded,
              loading: _saving,
              onPressed: _publish),
          TextButton(
            onPressed: () => context.pushReplacement('/add-product'),
            child: const Text('সব তথ্য লিখে দিতে চাই'),
          ),
        ],
      ),
    );
  }
}
