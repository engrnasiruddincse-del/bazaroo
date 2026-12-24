import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/speech_input.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/banglish.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/category_visuals.dart';
import '../../core/widgets/states.dart';
import '../../core/widgets/voice_input.dart';
import '../../data/models/service.dart';
import '../location/location_controller.dart';
import '../products/product_filter.dart';
import '../products/products_controller.dart';
import '../products/widgets/filter_sheet.dart';
import '../products/widgets/product_card.dart';
import '../services/services_controller.dart';
import '../services/widgets/business_card.dart';
import 'recent_searches_controller.dart';
import 'shop_search.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery = ''});
  final String initialQuery;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _controller = TextEditingController(text: widget.initialQuery);
  final _focus = FocusNode();
  late ProductFilter _filter = ProductFilter(query: widget.initialQuery);
  /// Shows every shop that fits, not only the nearest few.
  bool _allShops = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _submitted = widget.initialQuery.isNotEmpty;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _search(String q) {
    _controller.text = q;
    _controller.selection = TextSelection.collapsed(offset: q.length);
    ref.read(recentSearchesProvider.notifier).add(q);
    _focus.unfocus();
    setState(() {
      _filter = _filter.copyWith(query: q);
      _submitted = true;
    });
  }

  Future<void> _openFilters() async {
    final f = await showFilterSheet(context, _filter);
    if (f != null) {
      setState(() {
        _filter = f;
        _submitted = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(activeProductsProvider);
    final location = ref.watch(locationControllerProvider).location;
    final cats = ref.watch(categoriesProvider).asData?.value ?? const [];
    final query = _filter.query;
    final showResults =
        _submitted || query.isNotEmpty || _filter.activeCount > 0;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          focusNode: _focus,
          autofocus: widget.initialQuery.isEmpty,
          textInputAction: TextInputAction.search,
          onChanged: (v) => setState(() {
            _filter = _filter.copyWith(query: v);
            _submitted = false;
            _allShops = false;
          }),
          onSubmitted: _search,
          decoration: InputDecoration(
            hintText: 'কী খুঁজছেন?',
            filled: true,
            fillColor: AppColors.background,
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Radii.md),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Radii.md),
              borderSide: BorderSide.none,
            ),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.isEmpty
                ? VoiceInputButton(
                    onText: (text) => _search(spokenQuery(text)))
                : IconButton(
                    tooltip: 'মুছুন',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _controller.clear();
                      setState(() {
                        _filter = _filter.copyWith(query: '');
                        _submitted = false;
                      });
                    },
                  ),
          ),
        ),
        actions: [
          Badge(
            isLabelVisible: _filter.activeCount > 0,
            label: Text(Bn.digits(_filter.activeCount)),
            offset: const Offset(-6, 6),
            child: IconButton(
              tooltip: 'ফিল্টার',
              icon: const Icon(Icons.tune_rounded),
              onPressed: _openFilters,
            ),
          ),
        ],
      ),
      body: products.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorState(
            error: e,
            onRetry: () =>
                ref.read(productsControllerProvider.notifier).refresh()),
        data: (all) {
          if (!showResults) return _Discover(onSearch: _search);
          final results = applyProductFilter(all, _filter, location, cats);
          final suggestions = query.isEmpty || _submitted
              ? const <String>[]
              : all
                  .where((p) => matchesQuery(p, query, cats))
                  .map((p) => p.name)
                  .toSet()
                  .take(5)
                  .toList();
          final q = query.trim().toLowerCase();
          final kinds =
              ref.watch(serviceCategoriesProvider).asData?.value ?? const [];
          final services = q.isEmpty
              ? const <ServiceCategory>[]
              : kinds
                  .where((c) => matchesServiceCategory(c, q))
                  .take(4)
                  .toList();
          final shops = searchShops(
              ref.watch(sortedBusinessesProvider).asData?.value ?? const [],
              kinds,
              q,
              filter: _filter,
              from: location);
          final found = results.length + shops.length;
          final asBangla = toBanglaQuery(query.trim());
          return CustomScrollView(
            slivers: [
              if (asBangla != query.trim())
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                    child: Text('"${query.trim()}" লিখেছেন, "$asBangla" খুঁজছি',
                        style: Theme.of(context).textTheme.bodyMedium),
                  ),
                ),
              if (services.isNotEmpty)
                SliverList.list(children: [
                  for (final c in services)
                    ListTile(
                      leading: ServiceEmoji(c.emoji, size: 42),
                      title: Text(c.name),
                      subtitle: const Text('সেবা ও দোকান'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/services/${c.id}'),
                    ),
                  const Divider(),
                ]),
              if (suggestions.isNotEmpty)
                SliverList.list(children: [
                  for (final s in suggestions)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.north_west_rounded, size: 18),
                      title: Text(s),
                      onTap: () => _search(s),
                    ),
                  const Divider(),
                ]),
              if (shops.isNotEmpty)
                SliverList.list(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Text('দোকান ও সেবায় পাওয়া গেছে',
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  for (final h in _allShops ? shops : shops.take(4))
                    _ShopHitTile(h),
                  if (shops.length > 4 && !_allShops)
                    TextButton(
                      onPressed: () => setState(() => _allShops = true),
                      child: Text('আরও ${Bn.digits(shops.length - 4)}টি দেখুন'),
                    ),
                  const Divider(),
                ]),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 50,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    children: [
                      for (final s in SortOption.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(s.label),
                            selected: _filter.sort == s,
                            onSelected: s == SortOption.nearest &&
                                    !(location?.hasCoordinates ?? false)
                                ? null
                                : (_) => setState(
                                    () => _filter = _filter.copyWith(sort: s)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(
                    query.isEmpty
                        ? '${Bn.digits(results.length)}টি পণ্য'
                        : '"$query" এর জন্য ${Bn.digits(found)}টি ফলাফল',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              if (results.isEmpty && (shops.isNotEmpty || services.isNotEmpty))
                const SliverToBoxAdapter(child: SizedBox(height: 24))
              else if (results.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    emoji: '🔎',
                    title: 'কিছু পাওয়া যায়নি',
                    message: 'অন্য শব্দ দিয়ে খুঁজুন বা ফিল্টার পরিবর্তন করুন।',
                    actions: [
                      if (_filter.activeCount > 0)
                        FilledButton(
                          onPressed: () => setState(
                              () => _filter = _filter.clearRefinements()),
                          child: const Text('ফিল্টার মুছুন'),
                        ),
                    ],
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => ProductListTile(product: results[i]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ShopHitTile extends ConsumerWidget {
  const _ShopHitTile(this.hit);
  final ShopHit hit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (business: b, :item) = hit;
    final loc = ref.watch(locationControllerProvider).location;
    final km = distanceToBusiness(loc, b);
    final place = km == null
        ? b.locationLabel
        : Bn.distance(km, approximate: loc!.isApproximate);
    return ListTile(
      leading: BusinessPhoto(b, size: 46),
      title: Text(item?.name ?? b.name),
      subtitle: Text(
        item == null
            ? place
            : '${Bn.currency(item.price)}${item.unit.isEmpty ? '' : ' / ${item.unit}'} • ${b.name} • $place',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.push('/business/${b.id}'),
    );
  }
}

class _Discover extends ConsumerWidget {
  const _Discover({required this.onSearch});
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentSearchesProvider);
    final cats = ref.watch(categoriesProvider).asData?.value ?? const [];
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (recent.isNotEmpty) ...[
          Row(
            children: [
              Expanded(child: Text('সাম্প্রতিক খোঁজ', style: t.titleMedium)),
              TextButton(
                onPressed: () =>
                    ref.read(recentSearchesProvider.notifier).clear(),
                child: const Text('সব মুছুন'),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in recent)
                InputChip(
                  avatar: const Icon(Icons.history_rounded, size: 16),
                  label: Text(r),
                  onPressed: () => onSearch(r),
                  onDeleted: () =>
                      ref.read(recentSearchesProvider.notifier).remove(r),
                  deleteButtonTooltipMessage: 'মুছুন',
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        Text('জনপ্রিয় খোঁজ', style: t.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in AppConstants.popularSearches)
              ActionChip(
                avatar: const Icon(Icons.trending_up_rounded,
                    size: 16, color: AppColors.secondaryDark),
                label: Text(s),
                onPressed: () => onSearch(s),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text('ক্যাটাগরি দিয়ে খুঁজুন', style: t.titleMedium),
        const SizedBox(height: 8),
        for (final c in cats)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CategoryBadge(category: c, size: 40),
            title: Text(c.name),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(
                '/products?category=${c.id}&title=${Uri.encodeComponent(c.name)}'),
          ),
      ],
    );
  }
}
