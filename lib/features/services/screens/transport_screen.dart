import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/common.dart';
import '../../../core/widgets/pastel_tile.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('পরিবহন')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const SectionHeader(title: 'কোন গাড়ি লাগবে?'),
          PastelGrid(children: [
            for (final (i, id) in _ids.indexed)
              for (final c in cats.where((c) => c.id == id))
                PastelTile(
                  emoji: c.emoji,
                  title: c.name,
                  color: pastels[i % pastels.length],
                  onTap: () => context.push('/services/${c.id}'),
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
              label: 'আপনার গাড়ি যোগ করুন',
              icon: Icons.add_rounded,
              outlined: true,
              onPressed: () => context.push('/add-business?category=ride'),
            ),
          ),
        ],
      ),
    );
  }
}
