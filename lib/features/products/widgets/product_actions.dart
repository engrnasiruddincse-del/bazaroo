import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/commission.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/map_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/category_visuals.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/segmented_tabs.dart';
import '../../../data/models/location_info.dart';
import '../../../data/models/product.dart';
import '../../../data/models/spot.dart';
import '../../authentication/auth_controller.dart';
import '../../location/location_controller.dart';
import '../../maps/place_picker.dart';
import '../../orders/orders_controller.dart';

/// Opens the phone dialer with the number filled in; the user places the call.
Future<void> openDialer(BuildContext context, String name, String phone) async {
  try {
    final launched = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!launched) throw const AppFailure('ডায়ালার খোলা যায়নি');
  } catch (_) {
    if (!context.mounted) return;
    await Clipboard.setData(ClipboardData(text: phone));
    if (context.mounted) {
      showAppSnack(context, '$name: ${Bn.digits(phone)}। ডায়ালার খোলা যায়নি, নম্বরটি কপি করা হয়েছে।',
          kind: SnackKind.error);
    }
  }
}

Future<void> showReportSheet(BuildContext context, Product product) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ReportSheet(product: product),
  );
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.product});
  final Product product;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  String? _reason;
  final _details = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_reason == null) {
      showAppSnack(context, 'একটি কারণ নির্বাচন করুন', kind: SnackKind.error);
      return;
    }
    setState(() => _sending = true);
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.pop(context);
    showAppSnack(context, 'রিপোর্ট পাঠানো হয়েছে। আমরা দ্রুত পর্যালোচনা করব।',
        kind: SnackKind.success);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('পণ্যটি রিপোর্ট করুন',
                style: Theme.of(context).textTheme.titleLarge),
            Text(widget.product.name,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            RadioGroup<String>(
              groupValue: _reason,
              onChanged: (v) => setState(() => _reason = v),
              child: Column(
                children: [
                  for (final r in AppConstants.reportReasons)
                    RadioListTile<String>(
                      value: r,
                      title: Text(r),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                ],
              ),
            ),
            TextField(
              controller: _details,
              maxLines: 3,
              decoration: const InputDecoration(
                  hintText: 'বিস্তারিত লিখুন (ঐচ্ছিক)'),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'রিপোর্ট পাঠান',
              icon: Icons.flag_rounded,
              color: AppColors.error,
              loading: _sending,
              onPressed: _send,
            ),
          ],
        ),
      ),
    );
  }
}

/// Order placement sheet (cash on delivery, demo).
Future<void> showCheckoutSheet(BuildContext context, Product product) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CheckoutSheet(product: product),
  );
}

class _CheckoutSheet extends ConsumerStatefulWidget {
  const _CheckoutSheet({required this.product});
  final Product product;

  @override
  ConsumerState<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends ConsumerState<_CheckoutSheet> {
  final _form = GlobalKey<FormState>();
  double _qty = 1;
  late final _address = TextEditingController(
      text: ref.read(authControllerProvider)?.address ?? '');
  final _note = TextEditingController();
  bool _pickup = false;
  bool _placing = false;

  @override
  void dispose() {
    _address.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Where the buyer showed the delivery should go.
  Spot? _spot;

  LocationInfo? get _area =>
      ref.read(authControllerProvider)?.location ??
      ref.read(locationControllerProvider).location;

  /// Distance to the seller, only between two real points.
  double? get _km {
    final p = widget.product;
    if (!p.hasCoordinates || p.isApproximateLocation) return null;
    final area = _area;
    final to = _spot?.at ??
        (area != null && area.isGps && area.hasCoordinates
            ? LatLng(area.latitude!, area.longitude!)
            : null);
    return to == null
        ? null
        : MapService.roadGuessKm(LatLng(p.latitude!, p.longitude!), to);
  }

  double get _fee {
    if (_pickup) return 0;
    final district = _area?.district ??
        ref.read(locationControllerProvider).location?.district;
    return Pricing.deliveryFee(
        km: _km,
        sameDistrict: district != null && district == widget.product.district);
  }

  Future<void> _showOnMap() async {
    final area = _area;
    final spot = await pickPlace(context,
        title: 'কোথায় পৌঁছে দেবে?',
        near: area != null && area.hasCoordinates
            ? LatLng(area.latitude!, area.longitude!)
            : null);
    if (spot == null || !mounted) return;
    setState(() {
      _spot = spot;
      if (_address.text.trim().isEmpty) _address.text = spot.label;
    });
  }

  Future<void> _place() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _placing = true);
    try {
      final order = await ref.read(ordersControllerProvider.notifier).placeOrder(
            product: widget.product,
            quantity: _qty,
            address: _pickup ? '' : _address.text.trim(),
            note: _note.text.trim(),
            deliveryFee: _fee,
            deliveryAt: _pickup ? null : _spot?.at,
          );
      if (!mounted) return;
      final router = GoRouter.of(context);
      final rootContext = Navigator.of(context, rootNavigator: true).context;
      Navigator.pop(context);
      if (!rootContext.mounted) return;
      await showDialog(
        context: rootContext,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle_rounded,
              color: AppColors.success, size: 56),
          title: const Text('অর্ডার সম্পন্ন হয়েছে!'),
          content: Text(
            'আপনার অর্ডার ${Bn.digits(order.code)} বিক্রেতার কাছে পাঠানো হয়েছে। '
            'বিক্রেতা নিশ্চিত করলে আপনাকে জানানো হবে।',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('কেনাকাটা চালিয়ে যান'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                router.push('/order/${order.id}');
              },
              child: const Text('অর্ডার দেখুন'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _placing = false);
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final t = Theme.of(context).textTheme;
    final max = p.quantity <= 0 ? 1.0 : p.quantity;
    final subtotal = _qty * p.price;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('অর্ডার করুন', style: t.titleLarge),
              const SizedBox(height: 12),
              Row(
                children: [
                  AppImage(p.primaryImage,
                      width: 64,
                      height: 64,
                      borderRadius: BorderRadius.circular(12),
                      fallbackEmoji: emojiFor(p.categoryId)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.titleSmall),
                        Text('${Bn.currency(p.price)} / ${p.unit}',
                            style: t.bodyMedium?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Text('পরিমাণ (${p.unit})', style: t.titleSmall)),
                  _Stepper(
                    value: _qty,
                    min: 1,
                    max: max,
                    onChanged: (v) => setState(() => _qty = v),
                  ),
                ],
              ),
              Text('মজুদ আছে: ${Bn.number(p.quantity)} ${p.unit}',
                  style: t.bodySmall),
              const SizedBox(height: 14),
              SegmentedTabs(
                labels: const ['হোম ডেলিভারি', 'নিজে নিয়ে আসব'],
                index: _pickup ? 1 : 0,
                onChanged: (i) => setState(() => _pickup = i == 1),
              ),
              const SizedBox(height: 12),
              if (_pickup)
                Text('বিক্রেতার কাছ থেকে নিজে নিয়ে আসবেন: ${p.sellerName}',
                    style: t.bodyMedium)
              else ...[
              TextFormField(
                controller: _address,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'ডেলিভারি ঠিকানা',
                  prefixIcon: Icon(Icons.home_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'ডেলিভারি ঠিকানা দিন'
                    : null,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _showOnMap,
                  icon: Icon(_spot == null
                      ? Icons.map_outlined
                      : Icons.check_circle_rounded),
                  label: Text(
                      _spot == null
                          ? 'ম্যাপে জায়গাটি দেখান'
                          : 'ম্যাপে: ${_spot!.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                decoration: const InputDecoration(
                  labelText: 'বিক্রেতার জন্য নোট (ঐচ্ছিক)',
                  prefixIcon: Icon(Icons.sticky_note_2_outlined),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
                child: Column(
                  children: [
                    _SumRow('পণ্যের দাম', Bn.currency(subtotal)),
                    if (!_pickup)
                      _SumRow(
                          _km == null
                              ? 'ডেলিভারি চার্জ'
                              : 'ডেলিভারি চার্জ (প্রায় ${Bn.number(_km!)} কিমি)',
                          Bn.currency(_fee)),
                    const Divider(height: 18),
                    _SumRow('মোট', Bn.currency(subtotal + _fee), bold: true),
                    const SizedBox(height: 6),
                    const Row(
                      children: [
                        Icon(Icons.payments_outlined,
                            size: 18, color: AppColors.success),
                        SizedBox(width: 6),
                        Expanded(child: Text('পণ্য হাতে পেয়ে নগদ টাকা দেবেন')),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                label: 'অর্ডার নিশ্চিত করুন',
                icon: Icons.shopping_bag_rounded,
                loading: _placing,
                onPressed: _place,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SumRow extends StatelessWidget {
  const _SumRow(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'কমান',
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 44,
            child: Text(Bn.number(value),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
          ),
          IconButton(
            tooltip: 'বাড়ান',
            onPressed: value + 1 <= max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
