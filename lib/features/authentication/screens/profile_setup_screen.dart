import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/storage/local_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repository_providers.dart';
import '../../profile/widgets/profile_form.dart';
import '../auth_controller.dart';

/// Shown right after registration. Everything can be edited later from
/// প্রোফাইল → প্রোফাইল সম্পাদনা.
class ProfileSetupScreen extends ConsumerWidget {
  const ProfileSetupScreen({super.key});

  void _next(BuildContext context, WidgetRef ref) {
    final seen =
        ref.read(localStorageProvider).getBool(LocalStorage.kLocationPromptSeen);
    context.go(seen ? '/home' : '/location-permission');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('প্রোফাইল তৈরি করুন'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () => _next(context, ref),
            child: const Text('পরে করব'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'ক্রেতা ও বিক্রেতারা যেন আপনাকে সহজে চিনতে পারেন, তাই প্রোফাইলটি সাজিয়ে নিন। '
                'পরে যেকোনো সময় পরিবর্তন করা যাবে।',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),
              ProfileForm(
                user: user,
                submitLabel: 'সম্পন্ন করুন',
                onSaved: () => _next(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
