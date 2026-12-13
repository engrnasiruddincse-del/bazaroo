import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../location_controller.dart';
import '../widgets/location_picker_sheet.dart';

/// Friendly pre-permission screen shown once after sign-in.
class LocationPermissionScreen extends ConsumerWidget {
  const LocationPermissionScreen({super.key});

  Future<void> _enable(BuildContext context, WidgetRef ref) async {
    final status =
        await ref.read(locationControllerProvider.notifier).useCurrentLocation();
    if (!context.mounted) return;
    if (status == LocationStatus.ready) {
      final label = ref.read(locationControllerProvider).location?.shortLabel;
      showAppSnack(context, 'লোকেশন চালু হয়েছে: ${label ?? ''}',
          kind: SnackKind.success);
      context.go('/home');
    }
  }

  Future<void> _manual(BuildContext context) async {
    final picked = await showLocationPicker(context);
    if (picked != null && context.mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(locationControllerProvider);
    final t = Theme.of(context).textTheme;
    final failed = state.errorMessage != null;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    await ref
                        .read(locationControllerProvider.notifier)
                        .skipPrompt();
                    if (context.mounted) context.go('/home');
                  },
                  child: const Text('পরে করব'),
                ),
              ),
              const SizedBox(height: 12),
              const _MapIllustration(),
              const SizedBox(height: 32),
              Text('আপনার কাছাকাছি পণ্য খুঁজে নিন',
                  style: t.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Text(
                'আপনার আশেপাশের বিক্রেতা ও পণ্য দেখানোর জন্য আপনার অবস্থান প্রয়োজন।',
                style: t.bodyLarge?.copyWith(color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const _Point(
                  icon: Icons.near_me_outlined,
                  text: 'কাছের পণ্য আগে দেখবেন, দূরত্বসহ'),
              const _Point(
                  icon: Icons.shield_outlined,
                  text: 'শুধু অ্যাপ চালু থাকলে অবস্থান নেওয়া হয়'),
              const _Point(
                  icon: Icons.edit_location_alt_outlined,
                  text: 'চাইলে যেকোনো সময় এলাকা বদলাতে পারবেন'),
              if (failed) ...[
                const SizedBox(height: 12),
                LocationErrorPanel(
                  status: state.status,
                  onRetry: () => _enable(context, ref),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: 'আমার লোকেশন চালু করুন',
                  icon: Icons.my_location_rounded,
                  loading: state.isLoading,
                  onPressed: () => _enable(context, ref),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: 'নিজে এলাকা নির্বাচন করুন',
                  icon: Icons.edit_location_alt_outlined,
                  outlined: true,
                  onPressed: () => _manual(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

class _MapIllustration extends StatelessWidget {
  const _MapIllustration();

  @override
  Widget build(BuildContext context) {
    const size = 220.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final f in [1.0, 0.72, 0.46])
            Container(
              width: size * f,
              height: size * f,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.07 + (1 - f) * 0.1),
              ),
            ),
          const Icon(Icons.location_on_rounded,
              size: 72, color: AppColors.primary),
          const Positioned(top: 22, left: 30, child: _Pin('🥬')),
          const Positioned(top: 40, right: 18, child: _Pin('🐟')),
          const Positioned(bottom: 30, left: 18, child: _Pin('🐔')),
          const Positioned(bottom: 18, right: 40, child: _Pin('🥭')),
        ],
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin(this.emoji);
  final String emoji;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: AppShadows.lifted,
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: const TextStyle(fontSize: 22)),
    );
  }
}
