import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/services/location_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/location_info.dart';
import '../../../data/repositories/repository_providers.dart';
import '../location_controller.dart';

/// Opens the location selector.
///
/// When [applyToApp] is true the choice becomes the app-wide location
/// (home screen / nearby). Otherwise it is only returned – used by the sell
/// form and profile so a product location doesn't change the browse area.
Future<LocationInfo?> showLocationPicker(
  BuildContext context, {
  bool applyToApp = true,
  LocationInfo? initial,
  String title = 'এলাকা নির্বাচন করুন',
}) {
  return showModalBottomSheet<LocationInfo>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _LocationPickerSheet(
      applyToApp: applyToApp,
      initial: initial,
      title: title,
    ),
  );
}

class _LocationPickerSheet extends ConsumerStatefulWidget {
  const _LocationPickerSheet({
    required this.applyToApp,
    required this.initial,
    required this.title,
  });

  final bool applyToApp;
  final LocationInfo? initial;
  final String title;

  @override
  ConsumerState<_LocationPickerSheet> createState() =>
      _LocationPickerSheetState();
}

class _LocationPickerSheetState extends ConsumerState<_LocationPickerSheet> {
  String? _division;
  String? _district;
  String? _upazila;
  String? _union;
  late final TextEditingController _area;
  bool _gpsLoading = false;
  LocationStatus? _gpsError;

  @override
  void initState() {
    super.initState();
    final init = widget.initial ??
        (widget.applyToApp
            ? ref.read(locationControllerProvider).location
            : null);
    final repo = ref.read(locationRepositoryProvider);
    // Only pre-fill values that exist in the dataset.
    if (init != null &&
        repo.divisions.any((d) => d.name == init.division)) {
      _division = init.division;
      if (repo.districtsOf(_division).any((d) => d.name == init.district)) {
        _district = init.district;
        if (repo.upazilasOf(_district).any((u) => u.name == init.upazila)) {
          _upazila = init.upazila;
          if (repo.unionsOf(_district, _upazila).contains(init.union)) {
            _union = init.union;
          }
        }
      }
    }
    _area = TextEditingController(
        text: init?.source == LocationSource.manual ? init?.area ?? '' : '');
  }

  @override
  void dispose() {
    _area.dispose();
    super.dispose();
  }

  Future<void> _useGps() async {
    setState(() {
      _gpsLoading = true;
      _gpsError = null;
    });
    LocationInfo? info;
    LocationStatus status;
    if (widget.applyToApp) {
      status = await ref
          .read(locationControllerProvider.notifier)
          .useCurrentLocation();
      info = status == LocationStatus.ready
          ? ref.read(locationControllerProvider).location
          : null;
    } else {
      final (gps, result) =
          await ref.read(locationRepositoryProvider).detectCurrentLocation();
      info = result;
      status = switch (gps) {
        GpsStatus.success => LocationStatus.ready,
        GpsStatus.serviceDisabled => LocationStatus.serviceDisabled,
        GpsStatus.denied => LocationStatus.denied,
        GpsStatus.deniedForever => LocationStatus.deniedForever,
        GpsStatus.timeout => LocationStatus.timeout,
        GpsStatus.unavailable => LocationStatus.unavailable,
      };
    }
    if (!mounted) return;
    setState(() => _gpsLoading = false);
    if (info != null) {
      showAppSnack(context, 'আপনার বর্তমান অবস্থান পাওয়া গেছে',
          kind: SnackKind.success);
      Navigator.pop(context, info);
    } else {
      setState(() => _gpsError = status);
    }
  }

  Future<void> _saveManual() async {
    if (_division == null) {
      showAppSnack(context, 'অন্তত বিভাগ নির্বাচন করুন', kind: SnackKind.error);
      return;
    }
    final info = ref.read(locationRepositoryProvider).manualLocation(
          division: _division!,
          district: _district,
          upazila: _upazila,
          union: _union,
          area: _area.text.trim().isEmpty ? null : _area.text.trim(),
        );
    if (widget.applyToApp) {
      await ref.read(locationControllerProvider.notifier).setManual(info);
    }
    if (mounted) Navigator.pop(context, info);
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(locationRepositoryProvider);
    final t = Theme.of(context).textTheme;
    final districts = repo.districtsOf(_division);
    final upazilas = repo.upazilasOf(_district);
    final unions = repo.unionsOf(_district, _upazila);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: t.titleLarge),
            const SizedBox(height: 16),
            _GpsTile(loading: _gpsLoading, onTap: _gpsLoading ? null : _useGps),
            if (_gpsError != null) ...[
              const SizedBox(height: 10),
              LocationErrorPanel(status: _gpsError!, onRetry: _useGps),
            ],
            const SizedBox(height: 20),
            Row(children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text('অথবা নিজে নির্বাচন করুন', style: t.bodySmall),
              ),
              const Expanded(child: Divider()),
            ]),
            const SizedBox(height: 16),
            _Dropdown(
              key: const ValueKey('division'),
              label: 'বিভাগ নির্বাচন করুন',
              icon: Icons.map_outlined,
              value: _division,
              items: repo.divisions.map((d) => d.name).toList(),
              onChanged: (v) => setState(() {
                _division = v;
                _district = null;
                _upazila = null;
                _union = null;
              }),
            ),
            const SizedBox(height: 12),
            _Dropdown(
              key: ValueKey('district-$_division'),
              label: 'জেলা নির্বাচন করুন',
              icon: Icons.location_city_outlined,
              value: _district,
              items: districts.map((d) => d.name).toList(),
              enabled: _division != null,
              onChanged: (v) => setState(() {
                _district = v;
                _upazila = null;
                _union = null;
              }),
            ),
            const SizedBox(height: 12),
            _Dropdown(
              key: ValueKey('upazila-$_district'),
              label: 'উপজেলা নির্বাচন করুন',
              icon: Icons.holiday_village_outlined,
              value: _upazila,
              items: upazilas.map((u) => u.name).toList(),
              enabled: _district != null,
              onChanged: (v) => setState(() {
                _upazila = v;
                _union = null;
              }),
            ),
            const SizedBox(height: 12),
            _Dropdown(
              key: ValueKey('union-$_district-$_upazila'),
              label: unions.isEmpty && _upazila != null
                  ? 'ইউনিয়ন (নিচে এলাকায় লিখুন)'
                  : 'ইউনিয়ন নির্বাচন করুন',
              icon: Icons.cottage_outlined,
              value: _union,
              items: unions,
              enabled: unions.isNotEmpty,
              onChanged: (v) => setState(() => _union = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _area,
              decoration: const InputDecoration(
                labelText: 'এলাকা নির্বাচন করুন (গ্রাম/মহল্লা)',
                hintText: 'যেমন: মিরপুর-১০, পূর্ব পাড়া',
                prefixIcon: Icon(Icons.signpost_outlined),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'নিজে নির্বাচন করলে দূরত্ব জেলা সদরের ভিত্তিতে আনুমানিক দেখানো হবে।',
              style: t.bodySmall,
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _saveManual,
              icon: const Icon(Icons.check_rounded),
              label: const Text('এই এলাকা নির্বাচন করুন'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GpsTile extends StatelessWidget {
  const _GpsTile({required this.loading, required this.onTap});
  final bool loading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(Radii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                    color: AppColors.primary, shape: BoxShape.circle),
                child: loading
                    ? const Padding(
                        padding: EdgeInsets.all(11),
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white),
                      )
                    : const Icon(Icons.my_location_rounded,
                        color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('বর্তমান অবস্থান ব্যবহার করুন',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppColors.primaryDark)),
                    Text(
                      loading
                          ? 'আপনার অবস্থান খোঁজা হচ্ছে...'
                          : 'ফোনের GPS থেকে সঠিক অবস্থান নেওয়া হবে',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.primaryDark),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: items.contains(value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      items: [
        for (final i in items)
          DropdownMenuItem(
              value: i, child: Text(i, overflow: TextOverflow.ellipsis)),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}

/// Explains a GPS failure with the right recovery action.
class LocationErrorPanel extends ConsumerWidget {
  const LocationErrorPanel({super.key, required this.status, this.onRetry});

  final LocationStatus status;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = LocationState(status: status).errorMessage;
    if (message == null) return const SizedBox.shrink();
    final controller = ref.read(locationControllerProvider.notifier);
    final (label, action) = switch (status) {
      LocationStatus.serviceDisabled =>
        ('লোকেশন চালু করুন', controller.openLocationSettings),
      LocationStatus.deniedForever =>
        ('সেটিংস খুলুন', controller.openAppSettings),
      _ => ('আবার চেষ্টা করুন', () async => onRetry?.call()),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondaryLight,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_off_outlined,
                  color: AppColors.warning, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(message,
                    style: const TextStyle(fontSize: 13, height: 1.45)),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: action, child: Text(label)),
          ),
        ],
      ),
    );
  }
}
