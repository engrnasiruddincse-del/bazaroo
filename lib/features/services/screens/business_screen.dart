import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/photo_viewer.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/service.dart';
import '../../../data/models/verification.dart';
import '../../authentication/auth_controller.dart';
import '../../authentication/require_login.dart';
import '../../chat/chat_controller.dart';
import '../../products/widgets/product_actions.dart';
import '../../verify/verification_controller.dart';
import '../services_controller.dart';
import '../share_business.dart';
import '../widgets/business_card.dart';

/// Details, price list and booking / ordering for one business.
class BusinessScreen extends ConsumerStatefulWidget {
  const BusinessScreen({super.key, required this.businessId});
  final String businessId;

  @override
  ConsumerState<BusinessScreen> createState() => _BusinessScreenState();
}

class _BusinessScreenState extends ConsumerState<BusinessScreen> {
  /// offering id → quantity
  final _cart = <String, int>{};

  void _change(String id, int delta) => setState(() {
        final q = (_cart[id] ?? 0) + delta;
        q <= 0 ? _cart.remove(id) : _cart[id] = q;
      });

  Future<void> _whatsApp(Business b) async {
    final uri = Uri.parse('https://wa.me/88${b.phone}');
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) {
      showAppSnack(context, 'হোয়াটসঅ্যাপ খোলা যায়নি', kind: SnackKind.error);
    }
  }

  Future<void> _setOpen(Business b, bool open) async {
    try {
      await ref
          .read(businessesControllerProvider.notifier)
          .save(b.withOpen(open));
      if (!mounted) return;
      showAppSnack(
          context,
          open
              ? 'আবার খোলা হয়েছে, গ্রাহক দেখতে পাচ্ছেন'
              : 'বন্ধ রাখা হয়েছে, গ্রাহক এখন দেখবেন না',
          kind: SnackKind.success);
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  Future<void> _delete(Business b) async {
    final ok = await showConfirmDialog(
      context,
      title: 'মুছে ফেলবেন?',
      message: '"${b.name}" স্থায়ীভাবে মুছে যাবে। কিছু দিনের জন্য বন্ধ রাখতে চাইলে না মুছে "খোলা আছে" বন্ধ করুন।',
      confirmLabel: 'মুছে ফেলুন',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(businessesControllerProvider.notifier).delete(b.id);
      messenger.showSnackBar(SnackBar(content: Text('"${b.name}" মুছে ফেলা হয়েছে')));
      if (!mounted) return;
      context.canPop() ? context.pop() : context.go('/my-businesses');
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  Future<void> _chat(Business b) async {
    if (!requireLogin(context, ref)) return;
    final conv = await ref.read(chatControllerProvider.notifier).start(
        otherUserId: b.ownerId, otherName: b.name, otherAvatar: '');
    if (mounted) context.push('/chat/${conv.id}');
  }

  Future<void> _checkout(Business b, {bool quote = false}) async {
    if (!requireLogin(context, ref)) return;
    final lines = [
      if (!quote)
        for (final o in b.offerings)
          if (_cart[o.id] case final q?)
            BookingLine(name: o.name, price: o.price, quantity: q, unit: o.unit),
    ];
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CheckoutSheet(business: b, lines: lines, quote: quote),
    );
    if (done != true || !mounted) return;
    if (!quote) setState(_cart.clear);
    showAppSnack(
        context,
        quote
            ? 'অনুরোধ পাঠানো হয়েছে। দেখে দাম পাঠালে জানিয়ে দেব।'
            : b.isShop
                ? 'অর্ডার দোকানে পাঠানো হয়েছে'
                : 'বুকিংয়ের অনুরোধ পাঠানো হয়েছে',
        kind: SnackKind.success);
    context.push('/bookings');
  }

  @override
  Widget build(BuildContext context) {
    final b = ref.watch(businessByIdProvider(widget.businessId));
    if (b == null) {
      final loading = ref.watch(businessesControllerProvider).isLoading;
      return Scaffold(
        appBar: AppBar(),
        body: loading
            ? const LoadingView()
            : const EmptyState(emoji: '🏪', title: 'ব্যবসাটি পাওয়া যায়নি'),
      );
    }
    final cat = ref.watch(serviceCategoryByIdProvider(b.categoryId));
    final t = Theme.of(context).textTheme;
    final mine = b.ownerId == AppConstants.currentUserId;
    final count = _cart.values.fold(0, (a, c) => a + c);
    final total = b.offerings
        .fold<double>(0, (s, o) => s + o.price * (_cart[o.id] ?? 0));

    return Scaffold(
      appBar: AppBar(
        title: Text(b.name),
        actions: [
          IconButton(
            tooltip: 'শেয়ার করুন',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => shareBusiness(context, b, cat),
          ),
          if (!mine)
            IconButton(
              tooltip: 'অভিযোগ করুন',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => showReportSheet(context,
                  title: 'অভিযোগ করুন',
                  name: b.name,
                  reasons: AppConstants.businessReportReasons,
                  targetType: 'business',
                  targetId: b.id),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    BusinessPhoto(b, size: 76),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.name, style: t.titleMedium),
                          Text(cat?.name ?? '', style: t.bodySmall),
                          BusinessMeta(b),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!b.isOpen)
                      const StatusChip(
                        label: 'এখন বন্ধ',
                        color: AppColors.error,
                        icon: Icons.door_front_door_outlined,
                      ),
                    StatusChip(
                      label: b.isVerified ? 'যাচাই করা' : 'এখনো যাচাই হয়নি',
                      color:
                          b.isVerified ? AppColors.info : AppColors.textMuted,
                      icon: b.isVerified
                          ? Icons.verified_rounded
                          : Icons.info_outline_rounded,
                    ),
                    StatusChip(
                      label: switch ((b.isShop, b.homeService)) {
                        (true, true) => 'হোম ডেলিভারি',
                        (true, false) => 'দোকান থেকে নিতে হবে',
                        (false, true) => cat?.group == transportGroup
                            ? 'ডাকলে আসে'
                            : cat?.byDay ?? false
                                ? 'কাজের জায়গায় যায়'
                                : 'বাসায় এসে সেবা দেয়',
                        (false, false) => 'দোকানে যেতে হবে',
                      },
                      color: AppColors.primary,
                      icon: b.homeService
                          ? Icons.home_rounded
                          : Icons.storefront_rounded,
                    ),
                  ],
                ),
                if (b.teamSize > 0 ||
                    b.needsMeals ||
                    b.leadDays > 0 ||
                    b.materials != Materials.unsaid) ...[
                  const SizedBox(height: 10),
                  if (b.teamSize > 0)
                    _info(Icons.groups_rounded,
                        'একসাথে ${Bn.digits(b.teamSize)} জন পর্যন্ত আসতে পারেন'),
                  if (b.needsMeals)
                    _info(Icons.restaurant_rounded,
                        mine ? 'খাবার গ্রাহক দেবেন' : 'কাজের লোকের খাবার আপনাকে দিতে হবে'),
                  if (b.leadDays > 0)
                    _info(Icons.timer_outlined,
                        '${Bn.digits(b.leadDays)} দিন আগে অর্ডার দিতে হয়'),
                  if (b.materials != Materials.unsaid)
                    _info(Icons.construction_rounded, b.materials.forCustomer),
                ],
                if (b.about.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(b.about),
                ],
                const SizedBox(height: 10),
                _info(Icons.location_on_outlined, b.locationLabel),
                if (b.hours.isNotEmpty)
                  _info(Icons.schedule_rounded, b.hours),
                if (!mine) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _contact(Icons.call_rounded, 'কল',
                          () => openDialer(context, b.name, b.phone)),
                      const SizedBox(width: 8),
                      _contact(Icons.chat_rounded, 'WhatsApp',
                          () => _whatsApp(b)),
                      const SizedBox(width: 8),
                      _contact(Icons.forum_outlined, 'মেসেজ', () => _chat(b)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (b.photos.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('আগের কাজের ছবি', style: t.titleLarge),
            const SizedBox(height: 10),
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: b.photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => Semantics(
                  button: true,
                  label: 'কাজের ছবি ${Bn.digits(i + 1)}',
                  child: GestureDetector(
                    onTap: () => showPhoto(context, b.photos[i]),
                    child: AppImage(b.photos[i],
                        width: 110,
                        height: 110,
                        borderRadius: BorderRadius.circular(Radii.md),
                        fallbackEmoji: '🖼️'),
                  ),
                ),
              ),
            ),
          ],
          if (mine && !b.isVerified) _VerifyCard(),
          if (!mine && b.isOpen && b.quoteVisit) ...[
            const SizedBox(height: 18),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('ঠিক দাম জানতে চান?', style: t.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                      'কাজের জায়গা দেখে, মেপে দাম পাঠাবেন। দাম পছন্দ হলে তবেই কাজ শুরু।',
                      style: t.bodyMedium),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => _checkout(b, quote: true),
                    icon: const Icon(Icons.straighten_rounded),
                    label: const Text('এসে দেখে দাম বলুন'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Text(b.isShop ? 'পণ্যের তালিকা' : 'সেবা ও খরচ',
              style: t.titleLarge),
          const SizedBox(height: 10),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final (i, o) in b.offerings.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _offering(o, canOrder: !mine && b.isOpen, teamSize: b.teamSize),
                ],
              ],
            ),
          ),
          if (mine) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => context.push('/bookings?tab=incoming'),
              icon: const Icon(Icons.event_note_rounded),
              label: const Text('গ্রাহকের অনুরোধ দেখুন'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => shareBusiness(context, b, cat),
              icon: const Icon(Icons.share_rounded),
              label: const Text('নিজের পাতা শেয়ার করুন (WhatsApp, Facebook)'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => context.push('/edit-business/${b.id}'),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('দাম ও তথ্য বদলান'),
            ),
            const SizedBox(height: 10),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: SwitchListTile(
                value: b.isOpen,
                onChanged: (v) => _setOpen(b, v),
                title: const Text('খোলা আছে'),
                subtitle: Text(b.isOpen
                    ? 'ছুটিতে গেলে বন্ধ করে রাখুন'
                    : 'গ্রাহক এখন আপনাকে খুঁজে পাবেন না'),
              ),
            ),
            TextButton.icon(
              onPressed: () => _delete(b),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('মুছে ফেলুন'),
            ),
          ],
        ],
      ),
      bottomNavigationBar: count == 0
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: AppButton(
                  label:
                      '${b.isShop ? 'অর্ডার করুন' : 'বুকিং করুন'} • ${Bn.currency(total)}',
                  icon: b.isShop
                      ? Icons.shopping_basket_rounded
                      : Icons.event_available_rounded,
                  onPressed: () => _checkout(b),
                ),
              ),
            ),
    );
  }

  Widget _info(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textMuted),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ],
        ),
      );

  Widget _contact(IconData icon, String label, VoidCallback onTap) => Expanded(
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      );

  Widget _offering(Offering o, {required bool canOrder, int teamSize = 0}) {
    final q = _cart[o.id] ?? 0;
    final full = o.perWorker && teamSize > 0 && q >= teamSize;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(o.name, style: t.titleSmall),
                Text(
                  '${Bn.currency(o.price)}${o.unit.isEmpty ? '' : ' / ${o.unit}'}',
                  style: t.bodyMedium?.copyWith(color: AppColors.primaryDark),
                ),
              ],
            ),
          ),
          if (canOrder && q == 0)
            TextButton.icon(
              onPressed: () => _change(o.id, 1),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('যোগ করুন'),
            )
          else if (canOrder) ...[
            IconButton(
              tooltip: 'কমান',
              onPressed: () => _change(o.id, -1),
              icon: const Icon(Icons.remove_circle_outline_rounded),
            ),
            Text(Bn.digits(q), style: t.titleMedium),
            IconButton(
              tooltip: 'বাড়ান',
              onPressed: full ? null : () => _change(o.id, 1),
              icon: const Icon(Icons.add_circle_rounded),
              color: AppColors.primary,
            ),
          ],
        ],
      ),
    );
  }
}

class _CheckoutSheet extends ConsumerStatefulWidget {
  const _CheckoutSheet(
      {required this.business, required this.lines, this.quote = false});
  final Business business;
  final List<BookingLine> lines;

  /// Asks the worker to come, see the job and say a price.
  final bool quote;

  @override
  ConsumerState<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends ConsumerState<_CheckoutSheet> {
  static const _slots = [
    (9, 'সকাল ৯টা – ১২টা'),
    (12, 'দুপুর ১২টা – ৩টা'),
    (15, 'বিকাল ৩টা – ৬টা'),
    (18, 'সন্ধ্যা ৬টা – ৯টা'),
  ];

  final _form = GlobalKey<FormState>();
  late final _address = TextEditingController(
      text: ref.read(authControllerProvider)?.address ?? '');
  final _note = TextEditingController();
  late final _category = ref.read(serviceCategoryByIdProvider(b.categoryId));
  late final _byDay = (_category?.byDay ?? false) && !widget.quote;
  late final _building = _category?.building ?? false;
  late Materials _materials = switch (b.materials) {
    Materials.either => Materials.unsaid,
    final m => m,
  };

  /// Shops deliver as soon as they can, unless they make it to order.
  late final _asksDay =
      !b.isShop || b.leadDays > 0 || (_category?.toOrder ?? false);
  late final int _firstDay = b.isShop ? b.leadDays : 1;
  late int _day = _firstDay;
  int _hour = 9;
  int _days = 1;

  bool get _hiresWorkers =>
      widget.lines.any((l) => l.unit == Offering.workerUnit);
  List<BookingLine> get _lines => [
        for (final l in widget.lines)
          l.unit == Offering.workerUnit
              ? BookingLine(
                  name: l.name,
                  price: l.price,
                  quantity: l.quantity,
                  unit: l.unit,
                  days: _days)
              : l,
      ];

  String _dayName(int offset) => switch (offset) {
        0 => 'আজ',
        1 => 'আগামীকাল',
        _ => '${Bn.digits(_dayAt(offset).day)} ${Bn.months[_dayAt(offset).month - 1]}',
      };

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dayAt(_day),
      firstDate: _dayAt(_firstDay),
      lastDate: _dayAt(120),
      helpText: 'কোন তারিখে?',
      cancelText: 'থাক',
      confirmText: 'ঠিক আছে',
    );
    if (picked == null || !mounted) return;
    final today = _dayAt(0);
    setState(() => _day = DateTime.utc(picked.year, picked.month, picked.day)
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays);
  }
  bool _sending = false;

  Business get b => widget.business;
  bool get _needsAddress => b.homeService;
  double get _fee => b.isShop && b.homeService ? b.deliveryFee : 0;

  @override
  void dispose() {
    _address.dispose();
    _note.dispose();
    super.dispose();
  }

  DateTime _dayAt(int offset) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + offset);
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    if (b.materials == Materials.either && _materials == Materials.unsaid) {
      showAppSnack(context, 'মালামাল কে কিনবেন, বেছে নিন',
          kind: SnackKind.error);
      return;
    }
    setState(() => _sending = true);
    final user = ref.read(authControllerProvider);
    final now = DateTime.now();
    final day = _dayAt(_day);
    try {
      await ref.read(bookingsControllerProvider.notifier).create(Booking(
            id: 'k${now.microsecondsSinceEpoch}',
            businessId: b.id,
            businessName: b.name,
            businessOwnerId: b.ownerId,
            kind: b.kind,
            customerId: AppConstants.currentUserId,
            customerName: user?.name ?? 'আপনি',
            customerPhone: user?.phone ?? '',
            lines: _lines,
            needsMeals: b.needsMeals && !widget.quote,
            materials: _materials,
            quote: widget.quote,
            address: _needsAddress ? _address.text.trim() : b.locationLabel,
            createdAt: now,
            scheduledAt: _asksDay
                ? DateTime(day.year, day.month, day.day, _byDay ? 7 : _hour)
                : null,
            deliveryFee: _fee,
            note: _note.text.trim(),
          ));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final subtotal = _lines.fold<double>(0, (s, l) => s + l.total);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  widget.quote
                      ? 'এসে দেখে দাম বলার অনুরোধ'
                      : b.isShop
                          ? 'অর্ডার নিশ্চিত করুন'
                          : 'বুকিং নিশ্চিত করুন',
                  style: t.titleLarge),
              Text(b.name, style: t.bodySmall),
              const SizedBox(height: 12),
              if (widget.quote)
                Text(
                    'মিস্ত্রি এসে কাজ দেখবেন, তারপর মোট দাম আর কত দিন লাগবে জানাবেন। আপনি রাজি হলে তবেই কাজ শুরু হবে।',
                    style: t.bodyMedium)
              else ...[
                for (final l in _lines)
                  _row('${l.name} × ${l.amount}', Bn.currency(l.total)),
                if (_fee > 0) _row('ডেলিভারি চার্জ', Bn.currency(_fee)),
                const Divider(height: 18),
                _row('মোট', Bn.currency(subtotal + _fee), bold: true),
              ],
              if (b.materials == Materials.either) ...[
                const SizedBox(height: 14),
                Text('মালামাল কে কিনবেন?', style: t.titleSmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final (m, label) in const [
                      (Materials.labourOnly, 'আমি কিনব, শুধু মজুরি'),
                      (Materials.withMaterials, 'মিস্ত্রি কিনবেন'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _materials == m,
                        onSelected: (_) => setState(() => _materials = m),
                      ),
                  ],
                ),
              ] else if (_materials != Materials.unsaid) ...[
                const SizedBox(height: 8),
                Text(b.materials.forCustomer, style: t.bodyMedium),
              ],
              if (_hiresWorkers) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                        child: Text('কত দিন কাজ করবেন?', style: t.titleSmall)),
                    IconButton(
                      tooltip: 'দিন কমান',
                      onPressed:
                          _days > 1 ? () => setState(() => _days--) : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                    Text('${Bn.digits(_days)} দিন', style: t.titleMedium),
                    IconButton(
                      tooltip: 'দিন বাড়ান',
                      onPressed:
                          _days < 60 ? () => setState(() => _days++) : null,
                      icon: const Icon(Icons.add_circle_rounded),
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
              if (b.needsMeals && !widget.quote)
                Text('কাজের লোকের খাবার আপনাকে দিতে হবে।', style: t.bodyMedium),
              if (_asksDay) ...[
                const SizedBox(height: 14),
                Text(
                    widget.quote
                        ? 'কবে দেখতে আসবেন?'
                        : _hiresWorkers
                            ? 'কবে থেকে?'
                            : 'কবে দরকার?',
                    style: t.titleSmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final i in {
                      for (var n = 0; n < 5; n++) _firstDay + n,
                      _day,
                    })
                      ChoiceChip(
                        label: Text(_dayName(i)),
                        selected: _day == i,
                        onSelected: (_) => setState(() => _day = i),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.calendar_month_rounded, size: 18),
                      label: const Text('অন্য তারিখ'),
                      onPressed: _pickDay,
                    ),
                  ],
                ),
                if (!_byDay) ...[
                const SizedBox(height: 10),
                Text('কোন সময়ে?', style: t.titleSmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final (hour, label) in _slots)
                      ChoiceChip(
                        label: Text(label),
                        selected: _hour == hour,
                        onSelected: (_) => setState(() => _hour = hour),
                      ),
                  ],
                ),
                ],
              ],
              const SizedBox(height: 14),
              if (_needsAddress)
                TextFormField(
                  controller: _address,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: _byDay || _building ? 'কাজের জায়গা' : 'আপনার ঠিকানা',
                    prefixIcon: const Icon(Icons.home_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'আপনার ঠিকানা দিন'
                      : null,
                )
              else
                Text('আপনাকে যেতে হবে: ${b.locationLabel}',
                    style: t.titleSmall),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: _building
                      ? 'কী কাজ, কত বড় (যেমন: ৩ রুম রং)'
                      : _byDay
                      ? 'জমি কতটুকু, কী কাজ (ঐচ্ছিক)'
                      : _category?.toOrder ?? false
                          ? 'কেমন চাই, কী লেখা হবে (ঐচ্ছিক)'
                          : b.isShop
                              ? 'নোট (ঐচ্ছিক)'
                              : 'সমস্যা বা কাজের বিবরণ (ঐচ্ছিক)',
                  prefixIcon: const Icon(Icons.sticky_note_2_outlined),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                  b.isShop
                      ? 'পণ্য হাতে পেয়ে নগদ টাকা দেবেন।'
                      : _building
                          ? 'বড় কাজে সব টাকা আগে দেবেন না। কাজ যত এগোবে, ধাপে ধাপে দিন।'
                          : 'কাজ শেষে নগদ টাকা দেবেন।',
                  style: t.bodySmall),
              const SizedBox(height: 14),
              AppButton(
                label: b.isShop ? 'অর্ডার পাঠান' : 'অনুরোধ পাঠান',
                icon: Icons.send_rounded,
                loading: _sending,
                onPressed: _send,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final t = Theme.of(context).textTheme;
    final style = bold ? t.titleMedium : t.bodyMedium;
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

/// Asks an owner who is not checked yet to send the NID.
class _VerifyCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status =
        ref.watch(verificationControllerProvider).asData?.value.status;
    final pending = status == VerifyStatus.pending;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: SurfaceCard(
        onTap: () => context.push('/verify'),
        child: Row(
          children: [
            Icon(pending ? Icons.hourglass_top_rounded : Icons.verified_user_outlined,
                color: pending ? AppColors.warning : AppColors.info, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pending ? 'যাচাই চলছে' : 'পরিচয় যাচাই করুন',
                      style: t.titleSmall),
                  Text(
                      pending
                          ? 'হয়ে গেলে "যাচাই করা" চিহ্ন দেখা যাবে'
                          : 'এনআইডি দিলে "যাচাই করা" চিহ্ন পাবেন, গ্রাহক বেশি ভরসা করবেন',
                      style: t.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
