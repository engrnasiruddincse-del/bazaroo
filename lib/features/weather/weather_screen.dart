import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/states.dart';
import '../location/location_controller.dart';
import '../location/widgets/location_picker_sheet.dart';
import 'weather.dart';

/// Warning strip for home. Takes no space when there is nothing to warn about.
class WeatherAlertCard extends ConsumerWidget {
  const WeatherAlertCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alert = ref.watch(weatherProvider).asData?.value?.alert;
    if (alert == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: _Alert(day: alert.$1, text: alert.$2,
          onTap: () => context.push('/weather')),
    );
  }
}

class _Alert extends StatelessWidget {
  const _Alert({required this.day, required this.text, this.onTap});
  final String day;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.secondaryLight,
        borderRadius: BorderRadius.circular(Radii.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: AppColors.secondaryDark, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('$day $text',
                      style: Theme.of(context).textTheme.titleSmall),
                ),
              ],
            ),
          ),
        ),
      );
}

class WeatherScreen extends ConsumerWidget {
  const WeatherScreen({super.key});

  static const _weekdays = [
    'সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার',
    'রবিবার',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = ref.watch(locationControllerProvider).location;
    final t = Theme.of(context).textTheme;
    String deg(double v) => '${Bn.digits(v.round())}°';
    return Scaffold(
      appBar: AppBar(title: const Text('আবহাওয়া')),
      body: ref.watch(weatherProvider).when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorState(
                error: e, onRetry: () => ref.invalidate(weatherProvider)),
            data: (w) {
              if (w == null || w.days.isEmpty) {
                return EmptyState(
                  emoji: '📍',
                  title: 'আপনার এলাকা বেছে নিন',
                  message: 'এলাকা জানলে সেখানকার আবহাওয়া দেখাতে পারব।',
                  actions: [
                    FilledButton(
                        onPressed: () => showLocationPicker(context),
                        child: const Text('এলাকা নির্বাচন করুন')),
                  ],
                );
              }
              final today = w.days.first;
              return RefreshIndicator(
                onRefresh: () => ref.refresh(weatherProvider.future),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    SurfaceCard(
                      child: Column(
                        children: [
                          Text(loc?.shortLabel ?? '', style: t.titleMedium),
                          Text(today.emoji,
                              style: const TextStyle(fontSize: 64)),
                          Text(deg(w.now),
                              style: t.headlineMedium?.copyWith(fontSize: 40)),
                          Text(today.label, style: t.titleLarge),
                          Text(
                              'বৃষ্টির সম্ভাবনা ${Bn.digits(today.rainChance)}%',
                              style: t.bodyMedium),
                        ],
                      ),
                    ),
                    if (w.alert case final a?) ...[
                      const SizedBox(height: 12),
                      _Alert(day: a.$1, text: a.$2),
                    ],
                    const SizedBox(height: 12),
                    SurfaceCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final (i, d) in w.days.indexed)
                            ListTile(
                              leading: Text(d.emoji,
                                  style: const TextStyle(fontSize: 28)),
                              title: Text(switch (i) {
                                0 => 'আজ',
                                1 => 'আগামীকাল',
                                _ => _weekdays[d.date.weekday - 1],
                              }),
                              subtitle: Text(
                                  '${d.label}, বৃষ্টি ${Bn.digits(d.rainChance)}%'),
                              trailing: Text('${deg(d.high)} / ${deg(d.low)}',
                                  style: t.titleSmall),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('তথ্য: Open-Meteo.com',
                        textAlign: TextAlign.center, style: t.bodySmall),
                  ],
                ),
              );
            },
          ),
    );
  }
}
