import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/image_picker_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/bazaroo_logo.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';
import '../sell/sell_draft.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2000), _next);
  }

  void _next() {
    if (!mounted) return;
    final storage = ref.read(localStorageProvider);
    final loggedIn = ref.read(authControllerProvider) != null;
    if (!storage.getBool(LocalStorage.kOnboardingDone)) {
      context.go('/onboarding');
    } else if (!loggedIn && !storage.getBool(LocalStorage.kGuest)) {
      context.go('/login');
    } else if (!storage.getBool(LocalStorage.kLocationPromptSeen)) {
      context.go('/location-permission');
    } else {
      context.go('/home');
      if (loggedIn && storage.getBool(LocalStorage.kSellPhotoPending)) {
        _continueSelling(GoRouter.of(context), storage);
      }
    }
  }

  /// Android closed the app while the camera was open for a product photo:
  /// puts the photo back into the draft and reopens the selling page.
  Future<void> _continueSelling(GoRouter router, LocalStorage storage) async {
    final picker = ref.read(imagePickerServiceProvider);
    await storage.setBool(LocalStorage.kSellPhotoPending, false);
    var photos = const <String>[];
    try {
      photos = await picker.recoverLost();
    } catch (_) {
      // The photo is gone; the typed text is still in the draft.
    }
    final raw = storage.getJson(LocalStorage.kSellDraft);
    if (photos.isNotEmpty) {
      final draft = raw is Map
          ? SellDraft.fromJson(Map<String, dynamic>.from(raw))
          : const SellDraft();
      await storage.setJson(
          LocalStorage.kSellDraft,
          draft.withImages([...draft.images, ...photos]
              .take(AppConstants.maxPhotos)
              .toList()).toJson());
    } else if (raw is! Map) {
      return;
    }
    router.push('/add-product');
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    final fade = CurvedAnimation(
        parent: _c, curve: const Interval(0.4, 1, curve: Curves.easeOut));
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.gradientPrimary),
        child: Stack(
          children: [
            Positioned(
              top: -60,
              right: -40,
              child: _Blob(size: 200, color: Colors.white.withValues(alpha: 0.07)),
            ),
            Positioned(
              bottom: -80,
              left: -50,
              child: _Blob(
                  size: 260,
                  color: AppColors.secondary.withValues(alpha: 0.18)),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: scale,
                    child: const BazarooMark(size: 110, onDark: true),
                  ),
                  const SizedBox(height: 22),
                  FadeTransition(
                    opacity: fade,
                    child: Column(
                      children: [
                        const BazarooWordmark(fontSize: 40, onDark: true),
                        const SizedBox(height: 2),
                        const Text(
                          'বাজারু',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          AppConstants.taglineBn,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 40,
              child: FadeTransition(
                opacity: fade,
                child: Text(
                  AppConstants.taglineEn,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    letterSpacing: 1.2,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}
