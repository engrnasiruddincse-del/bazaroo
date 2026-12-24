import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/map_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/category_visuals.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/quantity_stepper.dart';
import '../../../core/widgets/segmented_tabs.dart';
import '../../../data/models/location_info.dart';
import '../../../data/models/product.dart';
import '../../../data/models/spot.dart';
import '../../../data/models/verification.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../authentication/auth_controller.dart';
import '../../authentication/require_login.dart';
import '../../cart/cart_controller.dart';
import '../../location/location_controller.dart';
import '../../maps/place_picker.dart';
import '../../orders/delivery_quote.dart';
import '../../orders/orders_controller.dart';
import '../../services/services_controller.dart';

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

/// Asks what is wrong with a product or person.
Future<void> showReportSheet(
  BuildContext context, {
  required String title,
  required String name,
  List<String> reasons = AppConstants.reportReasons,
  String targetType = 'product',
  String targetId = '',
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ReportSheet(
        title: title,
        name: name,
        reasons: reasons,
        targetType: targetType,
        targetId: targetId),
  );
}

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({
    required this.title,
    required this.name,
    required this.reasons,
    required this.targetType,
    required this.targetId,
  });
  final String title;
  final String name;
  final List<String> reasons;
  final String targetType;
  final String targetId;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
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
    try {
      await ref.read(reportRepositoryProvider).send(Report(
            targetType: widget.targetType,
            targetId: widget.targetId,
            targetName: widget.name,
            reason: _reason!,
            details: _details.text.trim(),
            createdAt: DateTime.now(),
          ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      return;
    }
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
            Text(widget.title,
                style: Theme.of(context).textTheme.titleLarge),
            Text(widget.name,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            RadioGroup<String>(
              groupValue: _reason,
              onChanged: (v) => setState(() => _reason = v),
              child: Column(
                children: [
                  for (final r in widget.reasons)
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

/// Order placement sheet (cash on delivery). All [lines] are one seller's.
Future<void> showCheckoutSheet(
    BuildContext context, WidgetRef ref, List<CartLine> lines) async {
  if (!requireLogin(context, ref)) return;
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CheckoutSheet(lines: lines),
  );
}

class _CheckoutSheet extends ConsumerStatefulWidget {
  const _CheckoutSheet({required this.lines});
  final List<CartLine> lines;

  @override
  ConsumerState<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends ConsumerState<_CheckoutSheet> {
  final _form = GlobalKey<FormState>();
  late final _quantities = [for (final l in widget.lines) l.quantity];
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

  Product get _first => widget.lines.first.product;

  /// Where the buyer showed the delivery should go.
  Spot? _spot;

  LocationInfo? get _area =>
      ref.read(authControllerProvider)?.location ??
      ref.read(locationControllerProvider).location;

  /// Distance to the seller, only between two real points.
  double? get _km {
    final p = _first;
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

  /// Like [_km], but also between district centres; only for heavy goods.
  double? get _roughKm {
    final p = _first;
    final area = _area;
    return !p.hasCoordinates || area == null || !area.hasCoordinates
        ? null
        : MapService.roadGuessKm(LatLng(p.latitude!, p.longitude!),
            LatLng(area.latitude!, area.longitude!));
  }

  DeliveryQuote get _quote {
    final district = _area?.district ??
        ref.read(locationControllerProvider).location?.district;
    return deliveryQuote(
      kg: [
        for (final (i, l) in widget.lines.indexed)
          goodsKg(l.product, _quantities[i]),
      ].fold(0.0, (a, b) => a + b),
      km: _km,
      roughKm: _roughKm,
      sameDistrict: district != null && district == _first.district,
    );
  }

  double get _fee => _pickup ? 0 : _quote.fee;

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
    final quote = _quote;
    if (!_pickup && !quote.possible) {
      showAppSnack(context, 'এত ভারী পণ্য দূরে পাঠানোর খরচ হিসাব করা যায়নি। ম্যাপে জায়গাটি দেখান বা নিজে নিয়ে আসুন।',
          kind: SnackKind.error);
      return;
    }
    setState(() => _placing = true);
    try {
      final order = await ref.read(ordersControllerProvider.notifier).placeOrder(
            lines: [
              for (final (i, l) in widget.lines.indexed)
                (product: l.product, quantity: _quantities[i]),
            ],
            address: _pickup ? '' : _address.text.trim(),
            note: _note.text.trim(),
            deliveryFee: _fee,
            deliveryAt: _pickup ? null : _spot?.at,
            byCourier: !_pickup && quote.mode == DeliveryMode.courier,
            vehicleId: _pickup ? null : quote.vehicleId,
          );
      ref
          .read(cartControllerProvider.notifier)
          .remove(widget.lines.map((l) => l.product.id));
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
    final t = Theme.of(context).textTheme;
    final subtotal = [
      for (final (i, l) in widget.lines.indexed)
        _quantities[i] * l.product.price,
    ].fold(0.0, (a, b) => a + b);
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
              for (final (i, l) in widget.lines.indexed) ...[
                _Line(
                  product: l.product,
                  quantity: _quantities[i],
                  onChanged: (v) => setState(() => _quantities[i] = v),
                ),
                const SizedBox(height: 10),
              ],
              SegmentedTabs(
                labels: const ['হোম ডেলিভারি', 'নিজে নিয়ে আসব'],
                index: _pickup ? 1 : 0,
                onChanged: (i) => setState(() => _pickup = i == 1),
              ),
              const SizedBox(height: 12),
              if (_pickup)
                Text('বিক্রেতার কাছ থেকে নিজে নিয়ে আসবেন: ${_first.sellerName}',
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
              if (!_pickup) ...[
                const SizedBox(height: 6),
                _DeliveryInfo(
                  quote: _quote,
                  mayKeep: !widget.lines.any((l) => spoilsOnTheWay(l.product)),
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
                          _quote.possible ? Bn.currency(_fee) : '—'),
                    const Divider(height: 18),
                    _SumRow('মোট', Bn.currency(subtotal + _fee), bold: true),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.payments_outlined,
                            size: 18, color: AppColors.success),
                        const SizedBox(width: 6),
                        Expanded(
                            child: Text(!_pickup &&
                                    _quote.mode == DeliveryMode.courier
                                ? 'কুরিয়ার অফিসে পণ্য নেওয়ার সময় টাকা দেবেন'
                                : 'পণ্য হাতে পেয়ে নগদ টাকা দেবেন')),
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

/// Who brings the goods, with a warning when they may spoil on the way.
class _DeliveryInfo extends ConsumerWidget {
  const _DeliveryInfo({required this.quote, required this.mayKeep});
  final DeliveryQuote quote;
  final bool mayKeep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final vehicle = quote.vehicleId == null
        ? null
        : ref.watch(serviceCategoryByIdProvider(quote.vehicleId!))?.name ??
            'গাড়ি';
    final weight = 'ওজন প্রায় ${Bn.number(quote.kg < 1 ? 1 : quote.kg.ceil())} কেজি';
    final (icon, title, note) = switch (quote.mode) {
      DeliveryMode.rider => (
          Icons.two_wheeler_rounded,
          'রাইডার বাসায় পৌঁছে দেবেন',
          weight,
        ),
      DeliveryMode.vehicle => (
          Icons.local_shipping_rounded,
          '$vehicle দিয়ে পৌঁছে দেওয়া হবে',
          '$weight, রাইডার একা নিতে পারবেন না',
        ),
      DeliveryMode.courier => (
          Icons.markunread_mailbox_rounded,
          'অন্য জেলা, তাই কুরিয়ারে যাবে',
          '$weight। ২-৩ দিন লাগতে পারে। কাছের কুরিয়ার অফিস থেকে নেবেন।',
        ),
      DeliveryMode.none => (
          Icons.info_outline_rounded,
          'ভারী পণ্য, দূরের জেলা',
          '$weight। খরচ জানতে ম্যাপে জায়গাটি দেখান।',
        ),
    };
    final warn = quote.mode == DeliveryMode.courier && !mayKeep;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warn ? AppColors.secondaryLight : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primaryDark),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleSmall),
                Text(note, style: t.bodySmall),
                if (warn) ...[
                  const SizedBox(height: 4),
                  Text(
                      'এই পণ্য পথে নষ্ট হতে পারে। অর্ডারের আগে বিক্রেতার সঙ্গে কথা বলুন।',
                      style: t.titleSmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(
      {required this.product, required this.quantity, required this.onChanged});
  final Product product;
  final double quantity;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        Row(
          children: [
            AppImage(p.primaryImage,
                width: 56,
                height: 56,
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
                      style: t.titleSmall
                          ?.copyWith(color: AppColors.primaryDark)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
                child: Text('মজুদ আছে: ${Bn.number(p.quantity)} ${p.unit}',
                    style: t.bodySmall)),
            QuantityStepper(
                value: quantity, max: p.quantity, onChanged: onChanged),
          ],
        ),
      ],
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
