import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/bazaroo_logo.dart';
import '../../chat/chat_controller.dart';
import '../../location/location_controller.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../../notifications/notifications_controller.dart';

class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = ref.watch(locationControllerProvider);
    final unread = ref.watch(unreadNotificationCountProvider);
    final unreadChats = ref.watch(unreadChatCountProvider);
    final t = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.gradientPrimary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.paddingOf(context).top + 10, 8, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const BazarooLogo(size: 36, onDark: true),
              const Spacer(),
              _HeaderIcon(
                icon: Icons.chat_bubble_outline_rounded,
                tooltip: 'বার্তা',
                badge: unreadChats,
                onTap: () => context.push('/chats'),
              ),
              _HeaderIcon(
                icon: Icons.notifications_none_rounded,
                tooltip: 'নোটিফিকেশন',
                badge: unread,
                onTap: () => context.push('/notifications'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Location selector
          Material(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(30),
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: () => showLocationPicker(context),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    loc.isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : Icon(
                            loc.location?.isGps == true
                                ? Icons.my_location_rounded
                                : Icons.location_on_rounded,
                            size: 18,
                            color: const Color(0xFFFFD166)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        loc.isLoading
                            ? 'অবস্থান খোঁজা হচ্ছে...'
                            : loc.location?.shortLabel ?? 'এলাকা নির্বাচন করুন',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall?.copyWith(color: Colors.white),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down_rounded,
                        color: Colors.white, size: 20),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'আপনার এলাকার বাজার এখন হাতের মুঠোয়!',
            style: t.titleLarge?.copyWith(color: Colors.white, fontSize: 20),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(Radii.md),
              elevation: 0,
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.md),
                onTap: () => context.push('/search'),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded,
                          color: AppColors.textMuted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('কী খুঁজছেন?',
                            style: t.bodyLarge
                                ?.copyWith(color: AppColors.textSubtle)),
                      ),
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.tune_rounded,
                            size: 18, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Badge(
        isLabelVisible: badge > 0,
        backgroundColor: AppColors.secondary,
        label: Text('$badge'),
        child: Icon(icon, color: Colors.white, size: 26),
      ),
    );
  }
}
