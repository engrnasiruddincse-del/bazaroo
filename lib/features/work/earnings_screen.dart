import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/commission.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/states.dart';
import '../../data/repositories/repository_providers.dart';
import 'earnings.dart';

/// Income from deliveries, trips and services, and what is owed to Bazaroo.
class EarningsScreen extends ConsumerWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(earningsProvider);
    final t = Theme.of(context).textTheme;
    final demo = ref.watch(appConfigProvider).isDemo;
    return Scaffold(
      appBar: AppBar(title: const Text('আমার আয়')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                  child: _Sum('আজ', e.onDay(DateTime.now()), AppColors.primary)),
              const SizedBox(width: 10),
              Expanded(child: _Sum('মোট', e.total, AppColors.primaryDark)),
            ],
          ),
          const SizedBox(height: 10),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                        child:
                            Text('বাজারুকে দিতে হবে', style: t.titleMedium)),
                    Text(Bn.currency(e.owed),
                        style: t.titleLarge?.copyWith(
                            color: e.blocked
                                ? AppColors.error
                                : AppColors.secondaryDark)),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (e.owed / Pricing.maxOwed).clamp(0.0, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                  color: e.blocked ? AppColors.error : AppColors.secondary,
                  backgroundColor: AppColors.surfaceMuted,
                ),
                const SizedBox(height: 8),
                Text(
                    e.blocked
                        ? 'বকেয়া শোধ করলে আবার নতুন কাজ নিতে পারবেন।'
                        : 'নগদ টাকা আপনার হাতে থাকে, তাই বাজারুর অংশ এখানে জমা হয়। ${Bn.currency(Pricing.maxOwed)} হলে শোধ করতে হবে।',
                    style: t.bodySmall),
                if (demo && e.owed > 0)
                  TextButton(
                    onPressed: () =>
                        ref.read(paidCommissionProvider.notifier).add(e.owed),
                    child: const Text('ডেমো: শোধ হয়েছে ধরুন'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('কাজের হিসাব', style: t.titleMedium),
          const SizedBox(height: 8),
          if (e.items.isEmpty)
            const EmptyState(
                compact: true,
                emoji: '💰',
                title: 'এখনো আয় নেই',
                message: 'ডেলিভারি, গাড়ি বা সেবার কাজ শেষ করলে এখানে আসবে।'),
          for (final i in e.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SurfaceCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.title, style: t.titleSmall),
                          Text('${i.work.label} • ${Bn.dateTime(i.at)}',
                              style: t.bodySmall),
                          Text(
                              'নিয়েছেন ${Bn.currency(i.gross)}, বাজারু ${Bn.currency(i.commission)}',
                              style: t.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('+${Bn.currency(i.net)}',
                        style: t.titleMedium
                            ?.copyWith(color: AppColors.primaryDark)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Sum extends StatelessWidget {
  const _Sum(this.label, this.value, this.color);
  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(Radii.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.bodyMedium?.copyWith(color: Colors.white)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(Bn.currency(value),
                style: t.headlineSmall?.copyWith(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
