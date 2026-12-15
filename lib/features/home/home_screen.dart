import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/common.dart';
import '../../core/widgets/states.dart';
import '../../data/models/product.dart';
import '../chat/chat_controller.dart';
import '../notifications/notifications_controller.dart';
import '../orders/orders_controller.dart';
import '../products/products_controller.dart';
import '../products/widgets/product_card.dart';
import '../seller_mode/seller_home.dart';
import '../weather/weather.dart';
import '../weather/weather_screen.dart';
import 'home_providers.dart';
import 'widgets/banner_carousel.dart';
import 'widgets/category_shortcuts.dart';
import 'widgets/home_header.dart';
import 'widgets/main_menu.dart';
import 'widgets/nearby_section.dart';
import 'widgets/sellers_row.dart';
import 'widgets/services_strip.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(sellersProvider);
    ref.invalidate(notificationsControllerProvider);
    ref.invalidate(chatControllerProvider);
    ref.invalidate(ordersControllerProvider);
    ref.invalidate(weatherProvider);
    await ref.read(productsControllerProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(activeProductsProvider);
    final selling = ref.watch(sellerModeProvider);
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        edgeOffset: 120,
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: HomeHeader()),
            const SliverToBoxAdapter(child: ModeSwitch()),
            if (selling)
              const SliverToBoxAdapter(child: SellerHome())
            else ...[
              const SliverToBoxAdapter(child: WeatherAlertCard()),
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              const SliverToBoxAdapter(child: BannerCarousel()),
              const SliverToBoxAdapter(child: MainMenu()),
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'পণ্যের ক্যাটাগরি',
                  onSeeAll: () => context.push('/categories'),
                ),
              ),
              const SliverToBoxAdapter(child: CategoryShortcuts()),
              const SliverToBoxAdapter(child: ServicesStrip()),
              if (products.hasError && !products.hasValue)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorState(
                    error: products.error!,
                    onRetry: () => _refresh(ref),
                  ),
                )
              else ...[
                const SliverToBoxAdapter(child: NearbySection()),
                _carousel(
                  context,
                  ref.watch(popularProductsProvider),
                  title: '🔥 জনপ্রিয় পণ্য',
                  subtitle: 'সবচেয়ে বেশি দেখা ও পছন্দ করা',
                  section: 'popular',
                ),
                _carousel(
                  context,
                  ref.watch(newestProductsProvider),
                  title: '✨ নতুন যুক্ত হয়েছে',
                  subtitle: 'সদ্য প্রকাশিত পণ্য',
                  section: 'newest',
                ),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: '⭐ জনপ্রিয় বিক্রেতা',
                    subtitle: 'বিশ্বস্ত ও উচ্চ রেটিংপ্রাপ্ত',
                    onSeeAll: () => context.push('/sellers'),
                  ),
                ),
                const SliverToBoxAdapter(child: PopularSellersRow()),
                _carousel(
                  context,
                  ref.watch(nationwideProductsProvider),
                  title: '🇧🇩 সারা দেশের পণ্য',
                  subtitle: 'দেশের বিভিন্ন জেলা থেকে',
                  section: 'nationwide',
                ),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: '💚 আপনার জন্য প্রস্তাবিত',
                    subtitle: 'আপনার পছন্দের ভিত্তিতে বাছাই করা',
                    onSeeAll: () =>
                        context.push('/products?section=recommended'),
                  ),
                ),
                _recommendedGrid(context, ref),
              ],
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  Widget _carousel(
    BuildContext context,
    AsyncValue<List<Product>> value, {
    required String title,
    required String subtitle,
    required String section,
  }) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: title,
            subtitle: subtitle,
            onSeeAll: () => context.push('/products?section=$section'),
          ),
          value.when(
            loading: () => const ProductCarouselSkeleton(),
            error: (_, _) => const SizedBox.shrink(),
            data: (list) => list.isEmpty
                ? const EmptyState(
                    compact: true,
                    emoji: '📦',
                    title: 'এখনো কোনো পণ্য নেই',
                  )
                : ProductCarousel(products: list.take(10).toList()),
          ),
        ],
      ),
    );
  }

  Widget _recommendedGrid(BuildContext context, WidgetRef ref) {
    final value = ref.watch(recommendedProductsProvider);
    final list = value.asData?.value;
    if (list == null) {
      return const SliverToBoxAdapter(child: ProductCarouselSkeleton());
    }
    final items = list.take(6).toList();
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: productGridDelegate(context),
        delegate: SliverChildBuilderDelegate(
          (_, i) => ProductCard(product: items[i]),
          childCount: items.length,
        ),
      ),
    );
  }
}
