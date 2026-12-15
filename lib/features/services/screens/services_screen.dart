import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/services/speech_input.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/pastel_tile.dart';
import '../../../core/widgets/states.dart';
import '../../../core/widgets/voice_input.dart';
import '../../../data/models/service.dart';
import '../../chat/widgets/chat_icon_button.dart';
import '../services_controller.dart';
import '../widgets/business_card.dart';

/// The "সেবা" tab: every service type and local shop.
class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key});

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cats =
        ref.watch(serviceCategoriesProvider).asData?.value ?? const [];
    final businesses = ref.watch(sortedBusinessesProvider);
    final pending = ref.watch(pendingIncomingBookingsProvider);
    final q = _search.text.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('সেবা ও দোকান'),
        actions: [
          const ChatIconButton(),
          IconButton(
            tooltip: 'আমার বুকিং',
            onPressed: () => context.push('/bookings'),
            icon: Badge(
              isLabelVisible: pending > 0,
              label: Text(Bn.digits(pending)),
              child: const Icon(Icons.event_note_outlined),
            ),
          ),
        ],
      ),
      body: businesses.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorState(
            error: e,
            onRetry: () => ref.invalidate(businessesControllerProvider)),
        data: (all) => ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'কোন সেবা বা দোকান লাগবে?',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: q.isEmpty
                      ? VoiceInputButton(
                          onText: (text) => setState(
                              () => _search.text = spokenQuery(text)))
                      : IconButton(
                          tooltip: 'মুছুন',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(_search.clear),
                        ),
                ),
              ),
            ),
            if (q.isEmpty)
              ..._browse(context, cats, all)
            else
              ..._results(cats, all, q),
          ],
        ),
      ),
    );
  }

  List<Widget> _browse(BuildContext context, List<ServiceCategory> cats,
      List<Business> all) {
    final groups = <String, List<ServiceCategory>>{};
    for (final c in cats) {
      groups.putIfAbsent(c.group, () => []).add(c);
    }
    return [
      for (final g in groups.entries) ...[
        SectionHeader(title: g.key),
        _CategoryGrid(g.value),
      ],
      const SectionHeader(title: 'আপনার কাছাকাছি'),
      for (final b in all.take(6)) _pad(BusinessCard(business: b)),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: SurfaceCard(
          onTap: () => context.push('/add-business'),
          child: Row(
            children: [
              const Icon(Icons.add_business_rounded,
                  color: AppColors.primary, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('আপনার সেবা বা দোকান যোগ করুন',
                        style: Theme.of(context).textTheme.titleSmall),
                    Text('পার্লার, মেকানিক, মুদি দোকান, যেকোনো ব্যবসা',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _results(
      List<ServiceCategory> cats, List<Business> all, String q) {
    final matchedCats = cats
        .where((c) =>
            c.name.toLowerCase().contains(q) ||
            c.group.toLowerCase().contains(q))
        .toList();
    final ids = matchedCats.map((c) => c.id).toSet();
    final matched = all
        .where((b) =>
            ids.contains(b.categoryId) ||
            b.name.toLowerCase().contains(q) ||
            b.locationLabel.toLowerCase().contains(q) ||
            b.offerings.any((o) => o.name.toLowerCase().contains(q)))
        .toList();
    return [
      const SizedBox(height: 16),
      if (matchedCats.isNotEmpty) _CategoryGrid(matchedCats),
      const SizedBox(height: 8),
      for (final b in matched) _pad(BusinessCard(business: b)),
      if (matchedCats.isEmpty && matched.isEmpty)
        const EmptyState(
          emoji: '🔍',
          title: 'কিছু পাওয়া যায়নি',
          message: 'অন্য শব্দে খুঁজে দেখুন, যেমন: এসি, পার্লার, মুদি।',
        ),
    ];
  }

  Widget _pad(Widget child) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: child);
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid(this.categories);
  final List<ServiceCategory> categories;

  @override
  Widget build(BuildContext context) => PastelGrid(children: [
        for (final (i, c) in categories.indexed)
          PastelTile(
            emoji: c.emoji,
            title: c.name,
            color: pastels[i % pastels.length],
            onTap: () => context.push('/services/${c.id}'),
          ),
      ]);
}

/// All providers in one category.
class BusinessListScreen extends ConsumerWidget {
  const BusinessListScreen({super.key, required this.categoryId});
  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cat = ref.watch(serviceCategoryByIdProvider(categoryId));
    return Scaffold(
      appBar: AppBar(title: Text(cat?.name ?? 'সেবা')),
      body: ref.watch(sortedBusinessesProvider).when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(businessesControllerProvider)),
            data: (all) {
              final list =
                  all.where((b) => b.categoryId == categoryId).toList();
              if (list.isEmpty) {
                return EmptyState(
                  emoji: cat?.emoji ?? '🛠️',
                  title: 'এখানে এখনো কেউ যুক্ত হয়নি',
                  message: 'আপনি কি এই সেবা দেন? প্রথম হিসেবে যোগ দিন।',
                  actions: [
                    FilledButton(
                      onPressed: () =>
                          context.push('/add-business?category=$categoryId'),
                      child: const Text('আমার ব্যবসা যোগ করুন'),
                    ),
                  ],
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => BusinessCard(business: list[i]),
              );
            },
          ),
    );
  }
}
