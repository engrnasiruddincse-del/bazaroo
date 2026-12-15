import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/common.dart';
import '../../services/services_controller.dart';
import '../../services/widgets/business_card.dart';

/// Shortcuts to the most used services and shops.
class ServicesStrip extends ConsumerWidget {
  const ServicesStrip({super.key});

  static const _ids = [
    'mudi', 'parlour', 'ac', 'bike', 'cleaning', 'maid', 'electric', 'restaurant',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats =
        ref.watch(serviceCategoriesProvider).asData?.value ?? const [];
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return Column(
      children: [
        SectionHeader(
          title: 'সেবা ও দোকান',
          subtitle: 'মেকানিক, পার্লার, বুয়া, মুদি বাজার',
          onSeeAll: () => context.go('/services'),
        ),
        SizedBox(
          height: 66 + 34 * scale,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final c in cats.where((c) => _ids.contains(c.id)))
                SizedBox(
                  width: 84,
                  child: InkWell(
                    onTap: () => context.push('/services/${c.id}'),
                    child: Column(
                      children: [
                        ServiceEmoji(c.emoji),
                        const SizedBox(height: 4),
                        Text(c.name,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12,
                                height: 1.2,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
