import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app_root.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/bazaroo_logo.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../authentication/auth_controller.dart';
import '../../location/location_controller.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../../notifications/notifications_controller.dart';
import '../../search/recent_searches_controller.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final loc = ref.watch(locationControllerProvider).location;
    final config = ref.watch(appConfigProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('সেটিংস')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined,
                      color: AppColors.primary),
                  title: const Text('নোটিফিকেশন'),
                  subtitle: const Text(
                      'বন্ধ থাকলে নতুন খবরের সংখ্যা দেখাবে না, তালিকায় সব থাকবে'),
                  value: ref.watch(notificationsEnabledProvider),
                  onChanged:
                      ref.read(notificationsEnabledProvider.notifier).set,
                ),
                const Divider(indent: 56, height: 1),
                ListTile(
                  leading: const Icon(Icons.location_on_outlined,
                      color: AppColors.primary),
                  title: const Text('আমার এলাকা'),
                  subtitle: Text(loc?.fullLabel ?? 'নির্বাচন করা হয়নি'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLocationPicker(context),
                ),
                const Divider(indent: 56, height: 1),
                ListTile(
                  leading: const Icon(Icons.my_location_rounded,
                      color: AppColors.primary),
                  title: const Text('লোকেশনের অনুমতি'),
                  subtitle: const Text('ফোনের সেটিংসে অনুমতি পরিবর্তন করুন'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => ref
                      .read(locationControllerProvider.notifier)
                      .openAppSettings(),
                ),
                const Divider(indent: 56, height: 1),
                ListTile(
                  leading: const Icon(Icons.history_rounded,
                      color: AppColors.primary),
                  title: const Text('খোঁজার ইতিহাস মুছুন'),
                  onTap: () {
                    ref.read(recentSearchesProvider.notifier).clear();
                    showAppSnack(context, 'খোঁজার ইতিহাস মুছে ফেলা হয়েছে',
                        kind: SnackKind.success);
                  },
                ),
                const Divider(indent: 56, height: 1),
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded,
                      color: AppColors.warning),
                  title: const Text('ডেমো ডেটা রিসেট করুন'),
                  subtitle: const Text('অর্ডার, মেসেজ, পোস্ট ও আপনার পণ্য শুরুর অবস্থায় ফিরবে'),
                  onTap: () async {
                    final ok = await showConfirmDialog(
                      context,
                      title: 'ডেমো ডেটা রিসেট করবেন?',
                      message: 'আপনার প্রকাশ করা পণ্য, অর্ডার, মেসেজ ও নোটিফিকেশন মুছে নমুনা ডেটা ফিরে আসবে।',
                      confirmLabel: 'রিসেট করুন',
                      destructive: true,
                      icon: Icons.restart_alt_rounded,
                    );
                    if (!ok) return;
                    await ref.read(localStorageProvider).wipe(keep: const {
                      LocalStorage.kDemoAccounts,
                      LocalStorage.kUserProfile,
                      LocalStorage.kGuest,
                      LocalStorage.kOnboardingDone,
                      LocalStorage.kLocationPromptSeen,
                      LocalStorage.kSelectedLocation,
                      LocalStorage.kCoverPhoto,
                      LocalStorage.kNotificationsEnabled,
                    });
                    if (context.mounted) AppRoot.restart(context);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (icon, title, route) in [
                  if (ref.watch(signedInProvider))
                    (Icons.lock_reset_rounded, 'পাসওয়ার্ড বদলান',
                        '/change-password'),
                  (Icons.description_outlined, 'ব্যবহারের শর্তাবলি', '/terms'),
                  (Icons.privacy_tip_outlined, 'গোপনীয়তা নীতি', '/privacy'),
                ]) ...[
                  ListTile(
                    leading: Icon(icon, color: AppColors.primary),
                    title: Text(title),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(route),
                  ),
                  const Divider(indent: 56, height: 1),
                ],
                if (ref.watch(signedInProvider))
                  ListTile(
                    leading: const Icon(Icons.delete_forever_outlined,
                        color: AppColors.error),
                    title: const Text('অ্যাকাউন্ট মুছে ফেলুন',
                        style: TextStyle(color: AppColors.error)),
                    onTap: () => context.push('/delete-account'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SurfaceCard(
            child: Column(
              children: [
                const BazarooLogo(size: 44),
                const SizedBox(height: 10),
                const Text(AppConstants.taglineBn,
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const Text(AppConstants.taglineEn,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                const SizedBox(height: 8),
                Text(
                  'সংস্করণ ${Bn.digits(AppConstants.appVersion)} • ${config.isDemo ? 'ডেমো মোড (লোকাল ডেটা)' : 'লাইভ'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                TextButton(
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: 'Bazaroo – বাজারু',
                    applicationVersion: Bn.digits(AppConstants.appVersion),
                  ),
                  child: const Text('লাইসেন্স তথ্য'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
