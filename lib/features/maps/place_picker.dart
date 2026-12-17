import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/map_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/voice_input.dart';
import '../../data/models/spot.dart';
import '../../data/repositories/repository_providers.dart';
import 'places.dart';
import 'route_map.dart';

/// Asks for a place: typed, spoken, saved, shown on the map or by GPS.
Future<Spot?> pickPlace(BuildContext context,
        {required String title, LatLng? near}) =>
    Navigator.of(context, rootNavigator: true).push<Spot>(MaterialPageRoute(
        builder: (_) => PlacePickerScreen(title: title, near: near)));

class PlacePickerScreen extends ConsumerStatefulWidget {
  const PlacePickerScreen({super.key, required this.title, this.near});
  final String title;

  /// Places around here come first.
  final LatLng? near;

  @override
  ConsumerState<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends ConsumerState<PlacePickerScreen> {
  final _text = TextEditingController();
  Timer? _wait;
  List<Spot>? _found;
  bool _searching = false;
  bool _offline = false;
  bool _locating = false;

  @override
  void dispose() {
    _wait?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _typed(String value) {
    _wait?.cancel();
    final q = value.trim();
    if (q.length < 2) {
      setState(() {
        _found = null;
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _wait = Timer(const Duration(milliseconds: 500), () => _search(q));
  }

  Future<void> _search(String q) async {
    List<Spot> found;
    var offline = false;
    try {
      found = await ref.read(mapServiceProvider).search(q, near: widget.near);
    } catch (_) {
      offline = true;
      found = _districts(q);
    }
    // A newer search is on its way.
    if (!mounted || _text.text.trim() != q) return;
    setState(() {
      _found = found;
      _offline = offline;
      _searching = false;
    });
  }

  /// Without internet only whole districts can be offered.
  List<Spot> _districts(String q) => [
        for (final d in ref.read(locationRepositoryProvider).divisions)
          for (final z in d.districts)
            if (Bn.normalize(z.name).contains(Bn.normalize(q)))
              Spot(
                  name: z.name,
                  detail: 'জেলার মাঝখান',
                  at: LatLng(z.lat, z.lng)),
      ];

  void _use(Spot spot) {
    ref.read(savedPlacesProvider.notifier).addRecent(spot);
    Navigator.pop(context, spot);
  }

  Future<void> _useGps() async {
    setState(() => _locating = true);
    final spot = await ref.read(locatorProvider).spot();
    if (!mounted) return;
    setState(() => _locating = false);
    if (spot == null) {
      showAppSnack(context, 'অবস্থান পাওয়া যায়নি। ফোনের লোকেশন (GPS) চালু করুন।',
          kind: SnackKind.error);
      return;
    }
    Navigator.pop(context, spot);
  }

  Future<void> _useMap() async {
    final spot = await Navigator.push<Spot>(
        context,
        MaterialPageRoute(
            builder: (_) => MapPinScreen(
                title: widget.title, start: widget.near)));
    if (spot != null && mounted) _use(spot);
  }

  Future<void> _useSlot(SavedSlot slot, {bool change = false}) async {
    final saved = ref.read(savedPlacesProvider).slots[slot];
    if (saved != null && !change) return Navigator.pop(context, saved);
    final spot = await Navigator.push<Spot>(
        context,
        MaterialPageRoute(
            builder: (_) => MapPinScreen(
                title: '${slot.label} কোথায়?',
                start: saved?.at ?? widget.near)));
    if (spot == null || !mounted) return;
    await ref.read(savedPlacesProvider.notifier).setSlot(slot, spot);
    if (!change && mounted) Navigator.pop(context, spot);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final saved = ref.watch(savedPlacesProvider);
    final found = _found;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _text,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'জায়গার নাম লিখুন বা বলুন',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: VoiceInputButton(
                  tooltip: 'জায়গার নাম বলুন',
                  onText: (s) {
                    _text.text = s.replaceAll(RegExp(r'[।?.]'), '').trim();
                    _typed(_text.text);
                  },
                ),
              ),
              onChanged: _typed,
            ),
          ),
          SizedBox(
              height: 3,
              child: _searching ? const LinearProgressIndicator() : null),
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                if (found == null) ...[
                  ListTile(
                    leading: _locating
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.4))
                        : const Icon(Icons.my_location_rounded,
                            color: AppColors.primary),
                    title: const Text('আমি এখন যেখানে আছি'),
                    onTap: _locating ? null : _useGps,
                  ),
                  ListTile(
                    leading:
                        const Icon(Icons.map_rounded, color: AppColors.primary),
                    title: const Text('ম্যাপে দেখিয়ে দিন'),
                    onTap: _useMap,
                  ),
                  const Divider(),
                  for (final slot in SavedSlot.values)
                    ListTile(
                      leading: Text(slot.emoji,
                          style: const TextStyle(fontSize: 22)),
                      title: Text(slot.label),
                      subtitle: Text(
                          saved.slots[slot]?.label ?? 'চেপে জায়গাটি সেভ করুন',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      trailing: saved.slots[slot] == null
                          ? null
                          : IconButton(
                              tooltip: '${slot.label} বদলান',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _useSlot(slot, change: true),
                            ),
                      onTap: () => _useSlot(slot),
                    ),
                  if (saved.recent.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text('আগের জায়গা', style: t.titleSmall),
                    ),
                    for (final s in saved.recent)
                      _tile(s, Icons.history_rounded),
                  ],
                ] else ...[
                  if (_offline)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                          'ইন্টারনেট থেকে জায়গা খোঁজা যাচ্ছে না। এখন শুধু জেলার নাম দিয়ে খুঁজতে পারবেন।',
                          style: t.bodyMedium
                              ?.copyWith(color: AppColors.error)),
                    ),
                  for (final s in found) _tile(s, Icons.place_outlined),
                  if (found.isEmpty && !_searching) ...[
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                          'এই নামে জায়গা পাওয়া যায়নি। কাছের বড় জায়গার নাম লিখুন অথবা ম্যাপে দেখিয়ে দিন।',
                          style: t.bodyMedium),
                    ),
                  ],
                  ListTile(
                    leading:
                        const Icon(Icons.map_rounded, color: AppColors.primary),
                    title: const Text('ম্যাপে দেখিয়ে দিন'),
                    onTap: _useMap,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(Spot s, IconData icon) => ListTile(
        leading: Icon(icon),
        title: Text(s.name),
        subtitle: s.detail.isEmpty
            ? null
            : Text(s.detail, maxLines: 1, overflow: TextOverflow.ellipsis),
        onTap: () => _use(s),
      );
}

/// Move the map under a fixed pin.
class MapPinScreen extends ConsumerStatefulWidget {
  const MapPinScreen({super.key, required this.title, this.start});
  final String title;
  final LatLng? start;

  @override
  ConsumerState<MapPinScreen> createState() => _MapPinScreenState();
}

class _MapPinScreenState extends ConsumerState<MapPinScreen> {
  final _map = MapController();
  late LatLng _at = widget.start ?? const LatLng(23.7806, 90.4070);
  bool _moved = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.start == null) _goToMe();
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _goToMe({bool asked = false}) async {
    final me = await ref.read(locatorProvider).position();
    if (!mounted) return;
    if (me == null) {
      if (asked) {
        showAppSnack(
            context, 'অবস্থান পাওয়া যায়নি। ফোনের লোকেশন (GPS) চালু করুন।',
            kind: SnackKind.error);
      }
      return;
    }
    // Do not pull the map away from someone already using it.
    if (!asked && _moved) return;
    _at = me;
    _map.move(me, 16);
  }

  Future<void> _done() async {
    setState(() => _busy = true);
    final at = _at;
    final spot = await ref.read(mapServiceProvider).nameOf(at) ??
        Spot(name: 'ম্যাপে দেখানো জায়গা', at: at);
    if (mounted) Navigator.pop(context, spot);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Stack(
          children: [
            FlutterMap(
              mapController: _map,
              options: MapOptions(
                backgroundColor: AppColors.surfaceMuted,
                initialCenter: _at,
                initialZoom: widget.start == null ? 12 : 16,
                minZoom: 6,
                maxZoom: 19,
                interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                onPositionChanged: (camera, byHand) {
                  _at = camera.center;
                  _moved = _moved || byHand;
                },
              ),
              children: mapLayers(const []),
            ),
            // The tip of the pin marks the middle of the map.
            const IgnorePointer(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 46),
                  child: Icon(Icons.location_on_rounded,
                      size: 52, color: AppColors.error),
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.small(
                heroTag: null,
                tooltip: 'আমার জায়গায় যান',
                onPressed: () => _goToMe(asked: true),
                child: const Icon(Icons.my_location_rounded),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('ম্যাপ সরিয়ে লাল পিনটি ঠিক জায়গায় আনুন',
                    textAlign: TextAlign.center),
                const SizedBox(height: 10),
                AppButton(
                    label: 'এই জায়গাটি নিন',
                    icon: Icons.check_rounded,
                    loading: _busy,
                    onPressed: _done),
              ],
            ),
          ),
        ),
      );
}
