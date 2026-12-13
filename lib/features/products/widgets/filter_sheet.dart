import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../location/location_controller.dart';
import '../product_filter.dart';
import '../products_controller.dart';

/// Bottom sheet for category / location / price / distance / sort.
Future<ProductFilter?> showFilterSheet(
  BuildContext context,
  ProductFilter current, {
  bool lockCategory = false,
}) {
  return showModalBottomSheet<ProductFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _FilterSheet(initial: current, lockCategory: lockCategory),
  );
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet({required this.initial, required this.lockCategory});
  final ProductFilter initial;
  final bool lockCategory;

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late ProductFilter _f = widget.initial;
  late final _min = TextEditingController(
      text: _f.minPrice == null ? '' : _f.minPrice!.toStringAsFixed(0));
  late final _max = TextEditingController(
      text: _f.maxPrice == null ? '' : _f.maxPrice!.toStringAsFixed(0));

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _apply() {
    final min = Bn.parseNumber(_min.text);
    final max = Bn.parseNumber(_max.text);
    Navigator.pop(
      context,
      _f.copyWith(minPrice: () => min, maxPrice: () => max),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cats = ref.watch(categoriesProvider).asData?.value ?? [];
    final districts = ref.watch(locationRepositoryProvider).allDistricts;
    final hasLocation = ref.watch(locationControllerProvider).hasCoordinates;

    Widget label(String s) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Text(s, style: t.titleSmall),
        );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: Row(
              children: [
                Expanded(child: Text('ফিল্টার ও সাজান', style: t.titleLarge)),
                TextButton(
                  onPressed: () {
                    _min.clear();
                    _max.clear();
                    setState(() {
                      _f = widget.lockCategory
                          ? _f.clearRefinements().copyWith(
                              categoryId: () => widget.initial.categoryId)
                          : _f.clearRefinements();
                    });
                  },
                  child: const Text('সব মুছুন'),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label('সাজান'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in SortOption.values)
                        ChoiceChip(
                          label: Text(s.label),
                          selected: _f.sort == s,
                          onSelected: s == SortOption.nearest && !hasLocation
                              ? null
                              : (_) => setState(() => _f = _f.copyWith(sort: s)),
                        ),
                    ],
                  ),
                  if (!widget.lockCategory) ...[
                    label('ক্যাটাগরি'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('সব'),
                          selected: _f.categoryId == null,
                          onSelected: (_) => setState(
                              () => _f = _f.copyWith(categoryId: () => null)),
                        ),
                        for (final c in cats)
                          ChoiceChip(
                            label: Text(c.name),
                            selected: _f.categoryId == c.id,
                            onSelected: (_) => setState(
                                () => _f = _f.copyWith(categoryId: () => c.id)),
                          ),
                      ],
                    ),
                  ],
                  label('জেলা'),
                  DropdownButtonFormField<String?>(
                    initialValue: _f.district,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.location_city_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('সব জেলা')),
                      for (final d in districts)
                        DropdownMenuItem<String?>(value: d, child: Text(d)),
                    ],
                    onChanged: (v) =>
                        setState(() => _f = _f.copyWith(district: () => v)),
                  ),
                  label('দামের সীমা (৳)'),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _min,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: 'সর্বনিম্ন'),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Text('—'),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _max,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: 'সর্বোচ্চ'),
                        ),
                      ),
                    ],
                  ),
                  label('দূরত্ব'),
                  if (!hasLocation)
                    Text('দূরত্ব ফিল্টারের জন্য আগে লোকেশন চালু করুন বা এলাকা নির্বাচন করুন।',
                        style: t.bodySmall?.copyWith(color: AppColors.warning))
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final km in AppConstants.distanceFilters)
                          ChoiceChip(
                            label: Text(Bn.distanceLabel(km)),
                            selected: _f.maxDistanceKm == km,
                            onSelected: (_) => setState(() =>
                                _f = _f.copyWith(maxDistanceKm: () => km)),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _apply,
                  child: const Text('ফলাফল দেখুন'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
