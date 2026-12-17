import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/storage/local_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/states.dart';
import '../../../data/models/product.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../home/home_providers.dart';
import '../../home/widgets/nearby_section.dart';
import '../../location/location_controller.dart';
import '../product_filter.dart';
import '../products_controller.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/product_card.dart';

enum ListSection { all, nearby, popular, newest, nationwide, recommended }

class ProductListArgs {
  const ProductListArgs({
    this.title,
    this.categoryId,
    this.section = ListSection.all,
    this.sellerId,
  });

  final String? title;
  final String? categoryId;
  final ListSection section;
  final String? sellerId;

  factory ProductListArgs.fromQuery(Map<String, String> q) => ProductListArgs(
        title: q['title'],
        categoryId: q['category'],
        sellerId: q['seller'],
        section: ListSection.values.firstWhere(
          (s) => s.name == q['section'],
          orElse: () => ListSection.all,
        ),
      );

  String get resolvedTitle =>
      title ??
      switch (section) {
        ListSection.nearby => 'আপনার আশেপাশের পণ্য',
        ListSection.popular => 'জনপ্রিয় পণ্য',
        ListSection.newest => 'নতুন যুক্ত হয়েছে',
        ListSection.nationwide => 'সারা দেশের পণ্য',
        ListSection.recommended => 'আপনার জন্য প্রস্তাবিত',
        ListSection.all => 'সব পণ্য',
      };

  SortOption get defaultSort => switch (section) {
        ListSection.nearby => SortOption.nearest,
        ListSection.popular => SortOption.popular,
        ListSection.recommended => SortOption.popular,
        _ => SortOption.newest,
      };
}

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key, required this.args});
  final ProductListArgs args;

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  late ProductFilter _filter = ProductFilter(
    categoryId: widget.args.categoryId,
    sellerId: widget.args.sellerId,
    sort: widget.args.defaultSort,
  );
  late bool _grid = ref
      .read(localStorageProvider)
      .getBool(LocalStorage.kHomeLayoutGrid, fallback: true);

  bool get _isNearby => widget.args.section == ListSection.nearby;

  List<Product> _source() {
    final AsyncValue<List<Product>> v = switch (widget.args.section) {
      ListSection.nearby => ref.watch(nearbyProductsProvider),
      ListSection.nationwide => ref.watch(nationwideProductsProvider),
      ListSection.recommended => ref.watch(recommendedProductsProvider),
      ListSection.popular ||
      ListSection.newest =>
        ref.watch(buyableProductsProvider),
      _ => ref.watch(activeProductsProvider),
    };
    return v.asData?.value ?? const [];
  }

  void _toggleLayout() {
    setState(() => _grid = !_grid);
    ref.read(localStorageProvider).setBool(LocalStorage.kHomeLayoutGrid, _grid);
  }

  Future<void> _openFilters() async {
    final f = await showFilterSheet(context, _filter,
        lockCategory: widget.args.categoryId != null);
    if (f != null) setState(() => _filter = f);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(productsControllerProvider);
    final location = ref.watch(locationControllerProvider).location;
    final cats = ref.watch(categoriesProvider).asData?.value ?? const [];
    final source = _source();
    final keepOrder = widget.args.section == ListSection.nationwide ||
        widget.args.section == ListSection.recommended;
    var items = applyProductFilter(source, _filter, location, cats);
    if (keepOrder && _filter.sort == SortOption.newest) {
      // Preserve curated order unless the user picks another sort.
      final ids = items.map((e) => e.id).toSet();
      items = source.where((p) => ids.contains(p.id)).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.args.resolvedTitle),
        actions: [
          IconButton(
            tooltip: 'খুঁজুন',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            tooltip: _grid ? 'তালিকা আকারে দেখুন' : 'গ্রিড আকারে দেখুন',
            icon: Icon(_grid ? Icons.view_list_rounded : Icons.grid_view_rounded),
            onPressed: _toggleLayout,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${Bn.digits(items.length)}টি পণ্য পাওয়া গেছে',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                _SortButton(
                  value: _filter.sort,
                  nearestEnabled: location?.hasCoordinates ?? false,
                  onChanged: (s) =>
                      setState(() => _filter = _filter.copyWith(sort: s)),
                ),
                const SizedBox(width: 8),
                Badge(
                  isLabelVisible: _filter.activeCount > 0,
                  label: Text(Bn.digits(_filter.activeCount)),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: _openFilters,
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('ফিল্টার'),
                  ),
                ),
              ],
            ),
          ),
          if (_isNearby)
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.only(bottom: 10),
              child: const DistanceFilterChips(),
            ),
          Expanded(
            child: async.isLoading && !async.hasValue
                ? const LoadingView(message: 'পণ্য লোড হচ্ছে...')
                : async.hasError && !async.hasValue
                    ? ErrorState(
                        error: async.error!,
                        onRetry: () => ref
                            .read(productsControllerProvider.notifier)
                            .refresh(),
                      )
                    : items.isEmpty
                        ? (_isNearby && _filter.activeCount == 0
                            ? const Center(child: NearbyEmptyState())
                            : EmptyState(
                                emoji: '🧺',
                                title: 'কোনো পণ্য পাওয়া যায়নি',
                                message: 'ফিল্টার পরিবর্তন করে আবার চেষ্টা করুন।',
                                actions: [
                                  if (_filter.activeCount > 0)
                                    FilledButton(
                                      onPressed: () => setState(() =>
                                          _filter = _filter.clearRefinements()),
                                      child: const Text('ফিল্টার মুছুন'),
                                    ),
                                ],
                              ))
                        : RefreshIndicator(
                            onRefresh: () => ref
                                .read(productsControllerProvider.notifier)
                                .refresh(),
                            child: _grid
                                ? GridView.builder(
                                    padding: const EdgeInsets.all(16),
                                    gridDelegate: productGridDelegate(context),
                                    itemCount: items.length,
                                    itemBuilder: (_, i) =>
                                        ProductCard(product: items[i]),
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.all(16),
                                    itemCount: items.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (_, i) =>
                                        ProductListTile(product: items[i]),
                                  ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({
    required this.value,
    required this.onChanged,
    required this.nearestEnabled,
  });

  final SortOption value;
  final ValueChanged<SortOption> onChanged;
  final bool nearestEnabled;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<SortOption>(
      tooltip: 'সাজান',
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final s in SortOption.values)
          PopupMenuItem(
            value: s,
            enabled: s != SortOption.nearest || nearestEnabled,
            child: Row(
              children: [
                Icon(
                  s == value
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(s.label),
              ],
            ),
          ),
      ],
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sort_rounded, size: 18),
            const SizedBox(width: 4),
            Text(value.label, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
