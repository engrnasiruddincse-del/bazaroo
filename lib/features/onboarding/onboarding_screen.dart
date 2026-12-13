import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/storage/local_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../data/repositories/repository_providers.dart';

class _Page {
  const _Page(this.title, this.body, this.emojis, this.color);
  final String title;
  final String body;
  final List<String> emojis;
  final Color color;
}

const _pages = [
  _Page(
    'আপনার পণ্য বিক্রি করুন',
    'ঘরে বসেই আপনার পণ্য পৌঁছে দিন সারা দেশের ক্রেতাদের কাছে।',
    ['🧑‍🌾', '🥬', '🐔', '📦'],
    AppColors.primary,
  ),
  _Page(
    'পছন্দের পণ্য খুঁজে নিন',
    'কৃষিপণ্য থেকে শুরু করে দৈনন্দিন প্রয়োজনীয় সবকিছু কিনুন সহজেই।',
    ['🛍️', '🥭', '👗', '📱'],
    AppColors.secondary,
  ),
  _Page(
    'আপনার এলাকার বাজার এখন অনলাইনে',
    'কাছের বিক্রেতাদের খুঁজে নিন এবং সহজেই কেনাবেচা করুন।',
    ['📍', '🏪', '🐟', '🤝'],
    Color(0xFF0E9F9A),
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  Future<void> _finish() async {
    await ref.read(localStorageProvider).setBool(LocalStorage.kOnboardingDone, true);
    if (mounted) context.go('/login');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _pages.length - 1;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: AnimatedOpacity(
                opacity: last ? 0 : 1,
                duration: const Duration(milliseconds: 200),
                child: TextButton(
                  onPressed: last ? null : _finish,
                  child: const Text('এড়িয়ে যান'),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        _Illustration(page: p),
                        const SizedBox(height: 36),
                        Text(p.title,
                            style: t.headlineSmall, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        Text(
                          p.body,
                          style: t.bodyLarge
                              ?.copyWith(color: AppColors.textMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (last) {
                      _finish();
                    } else {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                  child: Text(last ? 'শুরু করুন' : 'পরবর্তী'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.page});
  final _Page page;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context).width * 0.72;
    final e = page.emojis;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: page.color.withValues(alpha: 0.08),
            ),
          ),
          Container(
            width: size * 0.68,
            height: size * 0.68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: page.color.withValues(alpha: 0.14),
            ),
            alignment: Alignment.center,
            child: Text(e[0], style: TextStyle(fontSize: size * 0.26)),
          ),
          _Bubble(e[1], Alignment.topLeft, size),
          _Bubble(e[2], Alignment.topRight, size),
          _Bubble(e[3], Alignment.bottomRight, size),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.emoji, this.alignment, this.size);
  final String emoji;
  final Alignment alignment;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size * 0.24,
        height: size * 0.24,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: AppShadows.lifted,
        ),
        alignment: Alignment.center,
        child: Text(emoji, style: TextStyle(fontSize: size * 0.11)),
      ),
    );
  }
}
