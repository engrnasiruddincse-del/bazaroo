import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_image.dart';
import '../../../data/mock_data/mock_images.dart';

class _BannerData {
  const _BannerData(this.title, this.subtitle, this.cta, this.image, this.route,
      this.colors);
  final String title;
  final String subtitle;
  final String cta;
  final String image;
  final String route;
  final List<Color> colors;
}

final _banners = [
  _BannerData('মৌসুমি আমের উৎসব', 'রাজশাহীর বাগান থেকে সরাসরি আপনার ঘরে',
      'এখনই কিনুন', Img.mango, '/products?category=fruit&title=ফলমূল',
      const [Color(0xE6D97706), Color(0x33D97706)]),
  _BannerData('টাটকা মাছ, সরাসরি ঘাট থেকে', 'পদ্মার ইলিশ থেকে সুন্দরবনের চিংড়ি',
      'দেখুন', Img.fish, '/products?category=fish&title=মাছ ও সামুদ্রিক পণ্য',
      const [Color(0xE60369A1), Color(0x330369A1)]),
  _BannerData('আপনার পণ্য বিক্রি করুন', 'কোনো খরচ ছাড়াই সারা দেশের ক্রেতার কাছে',
      'বিক্রি শুরু করুন', Img.farmer, '/sell',
      const [Color(0xE60B6E40), Color(0x330B6E40)]),
];

class BannerCarousel extends StatefulWidget {
  const BannerCarousel({super.key});

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  final _controller = PageController(viewportFraction: 0.92);
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_controller.hasClients) return;
      final next = (_index + 1) % _banners.length;
      _controller.animateToPage(next,
          duration: const Duration(milliseconds: 500), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return Column(
      children: [
        SizedBox(
          height: 120 + 44 * scale,
          child: PageView.builder(
            controller: _controller,
            itemCount: _banners.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => _BannerCard(data: _banners[i]),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (i) {
            final active = i == _index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(6),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.data});
  final _BannerData data;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.xl),
        child: Material(
          child: InkWell(
            onTap: () => data.route == '/sell'
                ? context.go('/sell')
                : context.push(data.route),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(data.image),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: data.colors),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(data.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleLarge?.copyWith(color: Colors.white)),
                      const SizedBox(height: 2),
                      SizedBox(
                        width: MediaQuery.sizeOf(context).width * 0.55,
                        child: Text(data.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodyMedium
                                ?.copyWith(color: Colors.white.withValues(alpha: 0.92))),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(data.cta,
                            style: t.labelMedium
                                ?.copyWith(color: AppColors.text)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
