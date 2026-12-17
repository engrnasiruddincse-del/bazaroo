import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../authentication/auth_controller.dart';
import '../authentication/require_login.dart';
import '../orders/orders_controller.dart';
import '../../data/models/order.dart';
import '../seller_mode/order_announcer.dart';
import '../services/services_controller.dart';

/// Bottom navigation with a raised central "যোগ করুন" button.
/// Each tab keeps its own navigation stack and scroll state.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  void _go(int index) => shell.goBranch(
        index,
        initialLocation: index == shell.currentIndex,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(signedInProvider)) ref.watch(orderAnnouncerProvider);
    final pendingBookings = ref.watch(pendingIncomingBookingsProvider);
    final pendingSales = ref.watch(salesProvider).asData?.value
            .where((o) => o.status == OrderStatus.pending)
            .length ??
        0;

    return Scaffold(
      body: shell,
      extendBody: false,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'হোম',
                  selected: shell.currentIndex == 0,
                  onTap: () => _go(0),
                ),
                _NavItem(
                  icon: Icons.article_outlined,
                  activeIcon: Icons.article_rounded,
                  label: 'পোস্ট',
                  selected: shell.currentIndex == 1,
                  onTap: () => _go(1),
                ),
                Expanded(
                  child: _AddButton(
                    onTap: () => _showAddSheet(context),
                  ),
                ),
                _NavItem(
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long_rounded,
                  label: 'অর্ডার',
                  selected: shell.currentIndex == 2,
                  badge: ref.watch(signedInProvider)
                      ? pendingSales + pendingBookings
                      : 0,
                  onTap: () {
                    if (requireLogin(context, ref)) _go(2);
                  },
                ),
                _NavItem(
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  label: 'প্রোফাইল',
                  selected: shell.currentIndex == 3,
                  onTap: () => _go(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showAddSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icon, title, subtitle, route) in const [
              (Icons.mic_rounded, 'কথা বলে বা ছবি দিয়ে বিক্রি',
                  'সবচেয়ে সহজ, লিখতে হবে না', '/quick-sell'),
              (Icons.sell_rounded, 'পণ্য বিক্রি করুন',
                  'ছবি ও দাম দিয়ে পণ্য প্রকাশ করুন', '/add-product'),
              (Icons.storefront_rounded, 'সেবা বা দোকান যোগ করুন',
                  'পার্লার, মেকানিক, মুদি দোকান, যেকোনো ব্যবসা', '/add-business'),
              (Icons.two_wheeler_rounded, 'রাইডার বা চালক হোন',
                  'পণ্য পৌঁছে দিয়ে বা গাড়ি চালিয়ে আয়', '/work'),
              (Icons.article_rounded, 'পোস্ট করুন',
                  'প্রশ্ন, পরামর্শ বা যা লাগবে', '/new-post'),
            ])
              ListTile(
                leading: Icon(icon, color: AppColors.primary),
                title: Text(title),
                subtitle: Text(subtitle),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(route);
                },
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSubtle;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: InkResponse(
          onTap: onTap,
          radius: 36,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Badge(
                isLabelVisible: badge > 0,
                label: Text(Bn.digits(badge)),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Icon(selected ? activeIcon : icon,
                      key: ValueKey(selected), color: color, size: 25),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'যোগ করুন',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Raised circle sits partly above the bar.
            Positioned(
              top: -14,
              child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: AppColors.gradientWarm,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.secondary.withValues(alpha: 0.45),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.add_rounded,
                      color: Colors.white, size: 32),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 8,
              child: Text(
                'যোগ করুন',
                maxLines: 1,
                textAlign: TextAlign.center,
                overflow: TextOverflow.visible,
                softWrap: false,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
