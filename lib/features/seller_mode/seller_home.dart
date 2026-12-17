import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/storage/local_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/pastel_tile.dart';
import '../../core/widgets/segmented_tabs.dart';
import '../../core/widgets/states.dart';
import '../../data/models/order.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';
import '../authentication/require_login.dart';
import '../orders/orders_controller.dart';
import '../orders/widgets/order_card.dart';
import '../weather/weather_screen.dart';
import 'order_announcer.dart';

/// Whether home shows the selling side. Remembered between launches.
class SellerModeController extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(localStorageProvider).getBool(LocalStorage.kSellerMode);

  Future<void> set(bool selling) async {
    state = selling;
    await ref
        .read(localStorageProvider)
        .setBool(LocalStorage.kSellerMode, selling);
  }
}

final sellerModeProvider =
    NotifierProvider<SellerModeController, bool>(SellerModeController.new);

class ModeSwitch extends ConsumerWidget {
  const ModeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: SegmentedTabs(
          labels: const ['🛒  কিনব', '🌱  বেচব'],
          index: ref.watch(sellerModeProvider) && ref.watch(signedInProvider)
              ? 1
              : 0,
          onChanged: (i) {
            if (i == 1 && !requireLogin(context, ref)) return;
            ref.read(sellerModeProvider.notifier).set(i == 1);
          },
        ),
      );
}

/// Everything a seller needs, as a few large buttons.
class SellerHome extends ConsumerWidget {
  const SellerHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = (ref.watch(salesProvider).asData?.value ?? const <Order>[])
        .where((o) => o.status.isOpen)
        .toList()
      ..sort((a, b) => a.status.step.compareTo(b.status.step));
    final demo = ref.watch(appConfigProvider).isDemo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WeatherAlertCard(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: _Big(
                    icon: Icons.mic_rounded,
                    label: 'কথা বলে\nবিক্রি',
                    color: AppColors.primary,
                    onTap: () => context.push('/add-product?voice=1')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Big(
                    icon: Icons.photo_camera_rounded,
                    label: 'ছবি তুলে\nবিক্রি',
                    color: AppColors.secondaryDark,
                    onTap: () => context.push('/add-product?photo=1')),
              ),
            ],
          ),
        ),
        SectionHeader(
            title: 'চলমান অর্ডার',
            onSeeAll: () => context.push('/orders?tab=sales')),
        if (open.isEmpty)
          const EmptyState(
              compact: true, emoji: '🧾', title: 'এখন কোনো অর্ডার নেই'),
        for (final o in open.take(3))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: OrderCard(key: ValueKey(o.id), order: o, asSeller: true),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up_rounded,
                      color: AppColors.primary),
                  title: const Text('নতুন অর্ডার পড়ে শোনান'),
                  subtitle: const Text('অ্যাপ খোলা থাকলে বাংলায় বলবে'),
                  value: ref.watch(readOrdersProvider),
                  onChanged: (v) =>
                      ref.read(readOrdersProvider.notifier).set(v),
                ),
                if (demo)
                  ListTile(
                    leading: const Icon(Icons.play_circle_outline_rounded,
                        color: AppColors.primary),
                    title: const Text('নমুনা অর্ডার এনে দেখুন'),
                    subtitle: const Text('কীভাবে কাজ করে শেখার জন্য'),
                    onTap: () => ref
                        .read(ordersControllerProvider.notifier)
                        .addSampleSale(),
                  ),
              ],
            ),
          ),
        ),
        const SectionHeader(title: 'আমার দোকান'),
        PastelGrid(children: [
          for (final (i, (emoji, title, route)) in const [
            ('📦', 'আমার পণ্য', '/my-products'),
            ('👥', 'কাছের ক্রেতা', '/buyers'),
            ('💰', 'বিক্রির হিসাব', '/dashboard'),
            ('👨‍👩‍👧', 'পরিবারের সাহায্য', '/helpers'),
            ('🌦️', 'আবহাওয়া', '/weather'),
            ('📊', 'বাজারদর', '/prices'),
            ('🏪', 'আমার দোকান ও সেবা', '/my-businesses'),
            ('💬', 'মেসেজ', '/chats'),
            ('☎️', 'সাহায্য', '/help'),
          ].indexed)
            PastelTile(
                emoji: emoji,
                title: title,
                color: pastels[i % pastels.length],
                onTap: () => context.push(route)),
        ]),
      ],
    );
  }
}

class _Big extends StatelessWidget {
  const _Big(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        borderRadius: BorderRadius.circular(Radii.xl),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.xl),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
            child: Column(
              children: [
                Icon(icon, size: 52, color: Colors.white),
                const SizedBox(height: 6),
                Text(label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: Colors.white)),
              ],
            ),
          ),
        ),
      );
}
