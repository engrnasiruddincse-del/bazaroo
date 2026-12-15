import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/order.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../authentication/auth_controller.dart';
import '../../chat/chat_controller.dart';
import '../../favorites/favorites_controller.dart';
import '../../location/location_controller.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../../orders/orders_controller.dart';
import '../../products/products_controller.dart';
import '../../services/services_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(
      context,
      title: 'লগআউট করবেন?',
      message: 'আবার প্রবেশ করতে মোবাইল নম্বর ও পাসওয়ার্ড লাগবে।',
      confirmLabel: 'লগআউট',
      cancelLabel: 'না',
      destructive: true,
      icon: Icons.logout_rounded,
    );
    if (!ok) return;
    await ref.read(authControllerProvider.notifier).logout();
    if (context.mounted) {
      context.go('/login');
      showAppSnack(context, 'আপনি লগআউট করেছেন');
    }
  }

  Future<void> _language(BuildContext context, WidgetRef ref) async {
    final storage = ref.read(localStorageProvider);
    final current = storage.getString(LocalStorage.kLanguage) ?? 'bn';
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: RadioGroup<String>(
          groupValue: current,
          onChanged: (v) => Navigator.pop(ctx, v),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('ভাষা নির্বাচন করুন',
                    style: Theme.of(ctx).textTheme.titleLarge),
              ),
              const RadioListTile<String>(value: 'bn', title: Text('বাংলা')),
              const RadioListTile<String>(
                value: 'en',
                enabled: false,
                title: Text('English'),
                subtitle: Text('শীঘ্রই আসছে'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (choice != null) {
      await storage.setString(LocalStorage.kLanguage, choice);
      if (context.mounted) {
        showAppSnack(context, 'ভাষা: বাংলা', kind: SnackKind.success);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    final loc = ref.watch(locationControllerProvider).location;
    final myProducts = ref.watch(myProductsProvider).length;
    final favCount = ref.watch(favoritesControllerProvider).length;
    final purchases = ref.watch(purchasesProvider).asData?.value.length ?? 0;
    final pendingSales = ref
            .watch(salesProvider)
            .asData
            ?.value
            .where((o) => o.status == OrderStatus.pending)
            .length ??
        0;
    final pendingBookings = ref.watch(pendingIncomingBookingsProvider);
    final unreadChats = ref.watch(unreadChatCountProvider);
    final t = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppColors.gradientPrimary,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              padding: EdgeInsets.fromLTRB(
                  20, MediaQuery.paddingOf(context).top + 16, 12, 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text('প্রোফাইল',
                          style: t.titleLarge?.copyWith(color: Colors.white)),
                      const Spacer(),
                      IconButton(
                        tooltip: 'সেটিংস',
                        onPressed: () => context.push('/settings'),
                        icon: const Icon(Icons.settings_outlined,
                            color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      AppAvatar(url: user?.avatarUrl, size: 76, name: user?.name),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user?.name ?? 'অতিথি',
                                style: t.titleLarge?.copyWith(color: Colors.white)),
                            Text(Bn.digits(user?.phone ?? ''),
                                style: t.bodyMedium?.copyWith(color: Colors.white70)),
                            if ((user?.address ?? '').isNotEmpty)
                              Text(user!.address,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodySmall?.copyWith(color: Colors.white70)),
                            const SizedBox(height: 4),
                            InkWell(
                              onTap: () => showLocationPicker(context),
                              child: Row(
                                children: [
                                  const Icon(Icons.location_on_rounded,
                                      size: 16, color: Color(0xFFFFD166)),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      loc?.shortLabel ?? 'এলাকা নির্বাচন করুন',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.bodySmall?.copyWith(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'প্রোফাইল সম্পাদনা',
                        onPressed: () => context.push('/edit-profile'),
                        icon: const Icon(Icons.edit_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _Count(value: myProducts, label: 'আমার পণ্য',
                          onTap: () => context.push('/my-products')),
                      _Count(value: purchases, label: 'কেনাকাটা',
                          onTap: () => context.push('/orders')),
                      _Count(value: favCount, label: 'পছন্দের',
                          onTap: () => context.push('/favorites')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList.list(children: [
              _Group(children: [
                _Item(Icons.account_circle_outlined, 'আমার প্রোফাইল পাতা দেখুন',
                    () => context.push('/seller/${AppConstants.currentUserId}')),
                _Item(Icons.chat_bubble_outline_rounded, 'মেসেজ',
                    () => context.push('/chats'), badge: unreadChats),
                _Item(Icons.inventory_2_outlined, 'আমার পণ্য',
                    () => context.push('/my-products')),
                _Item(Icons.receipt_long_outlined, 'আমার অর্ডার',
                    () => context.push('/orders'), badge: pendingSales),
                _Item(Icons.event_note_outlined, 'সেবা ও দোকানের বুকিং',
                    () => context.push('/bookings'), badge: pendingBookings),
                _Item(Icons.favorite_border_rounded, 'আমার পছন্দের তালিকা',
                    () => context.push('/favorites')),
                _Item(Icons.dashboard_outlined, 'বিক্রেতা ড্যাশবোর্ড',
                    () => context.push('/dashboard')),
                _Item(Icons.two_wheeler_rounded, 'রাইডার ও চালকের কাজ',
                    () => context.push('/work')),
                _Item(Icons.account_balance_wallet_outlined, 'আমার আয়',
                    () => context.push('/earnings')),
                _Item(Icons.family_restroom_rounded, 'পরিবারের সাহায্যকারী',
                    () => context.push('/helpers')),
                _Item(Icons.add_business_outlined, 'সেবা বা দোকান যোগ করুন',
                    () => context.push('/add-business')),
              ]),
              const SizedBox(height: 12),
              _Group(children: [
                _Item(Icons.person_outline_rounded, 'প্রোফাইল সম্পাদনা',
                    () => context.push('/edit-profile')),
                _Item(Icons.translate_rounded, 'ভাষা',
                    () => _language(context, ref), trailingText: 'বাংলা'),
                _Item(Icons.settings_outlined, 'সেটিংস',
                    () => context.push('/settings')),
                _Item(Icons.support_agent_rounded, 'সাহায্য ও যোগাযোগ',
                    () => context.push('/help')),
              ]),
              const SizedBox(height: 12),
              _Group(children: [
                _Item(Icons.logout_rounded, 'লগআউট', () => _logout(context, ref),
                    color: AppColors.error),
              ]),
              const SizedBox(height: 16),
              Center(
                child: Text('Bazaroo ডেমো সংস্করণ ১.৫.০',
                    style: t.bodySmall),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.value, required this.label, required this.onTap});
  final int value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(Bn.digits(value),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
              Text(label,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) const Divider(indent: 56, height: 1),
          ],
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.icon, this.label, this.onTap,
      {this.color, this.badge = 0, this.trailingText});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final int badge;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color ?? AppColors.primary),
      title: Text(label, style: TextStyle(color: color)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge > 0)
            Badge(label: Text(Bn.digits(badge)), backgroundColor: AppColors.secondary),
          if (trailingText != null)
            Text(trailingText!, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: color ?? AppColors.textSubtle),
        ],
      ),
    );
  }
}
