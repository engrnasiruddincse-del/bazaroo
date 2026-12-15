import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/commission.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/pastel_tile.dart';
import '../../work/jobs_controller.dart';
import '../services_controller.dart';
import '../widgets/business_card.dart';

/// Vehicles to hire, then the nearest drivers and transport businesses.
class TransportScreen extends ConsumerWidget {
  const TransportScreen({super.key});

  static const _ids = [
    'ride', 'ridecng', 'rentcar', 'van', 'truck', 'tractor', 'ambulance',
    'shifting',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats =
        ref.watch(serviceCategoriesProvider).asData?.value ?? const [];
    final nearby =
        (ref.watch(sortedBusinessesProvider).asData?.value ?? const [])
            .where((b) => _ids.contains(b.categoryId))
            .toList();
    final trips = ref.watch(myTripsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('পরিবহন')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (trips.isNotEmpty) ...[
            const SectionHeader(title: 'আমার যাত্রা'),
            for (final j in trips.take(3))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: SurfaceCard(
                  padding: EdgeInsets.zero,
                  onTap: () => context.push('/trip/${j.id}'),
                  child: ListTile(
                    title: Text('${j.title}: ${j.dropoff}'),
                    subtitle: Text(jobHeadline(j)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
              ),
          ],
          const SectionHeader(title: 'কোন গাড়ি লাগবে?'),
          PastelGrid(children: [
            for (final (i, id) in _ids.indexed)
              for (final c in cats.where((c) => c.id == id))
                PastelTile(
                  emoji: c.emoji,
                  title: c.name,
                  color: pastels[i % pastels.length],
                  onTap: () => context.push(Pricing.tripFares.containsKey(c.id)
                      ? '/book-trip?vehicle=${c.id}'
                      : '/services/${c.id}'),
                ),
          ]),
          if (nearby.isNotEmpty) ...[
            const SectionHeader(title: 'আপনার কাছাকাছি'),
            for (final b in nearby)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: BusinessCard(business: b),
              ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: AppButton(
              label: 'গাড়ি চালিয়ে আয় করুন',
              icon: Icons.directions_car_rounded,
              outlined: true,
              onPressed: () => context.push('/work'),
            ),
          ),
          TextButton(
            onPressed: () => context.push('/add-business?category=ride'),
            child: const Text('আপনার পরিবহন ব্যবসা যোগ করুন'),
          ),
        ],
      ),
    );
  }
}
